import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/services/audio_sync.dart';
import 'package:lume/services/sync_service.dart';
import 'package:lume/services/tool_locator.dart';
import 'package:path/path.dart' as p;

import 'support/talk.dart';

/// Speech flags (10 ms windows) for [spans] over [seconds].
Uint8List _flags(List<(double, double)> spans, double seconds) {
  final out = Uint8List((seconds * 100).round());
  for (final (a, b) in spans) {
    for (var i = (a * 100).round(); i < (b * 100).round(); i++) {
      if (i >= 0 && i < out.length) out[i] = 1;
    }
  }
  return out;
}

/// 8 kHz 16-bit mono with a buzz where [spans] are and hiss elsewhere.
Uint8List _sound(List<(double, double)> spans, double seconds) {
  final random = math.Random(3);
  final samples = Int16List((seconds * 8000).round());
  for (var i = 0; i < samples.length; i++) {
    samples[i] = random.nextInt(120) - 60;
  }
  for (final (a, b) in spans) {
    for (var i = (a * 8000).round(); i < (b * 8000).round(); i++) {
      if (i < samples.length) samples[i] = (9000 * math.sin(i * 0.9)).round();
    }
  }
  return samples.buffer.asUint8List();
}

void main() {
  final lines = talk(11);
  final length = lines.last.$2 + 10;

  group('parseCues', () {
    test('reads SRT, WebVTT and ASS times', () {
      expect(parseCues('1\n00:01:02,500 --> 00:01:04,000\nHi\n'), [
        (
          start: const Duration(minutes: 1, seconds: 2, milliseconds: 500),
          end: const Duration(minutes: 1, seconds: 4),
        ),
      ]);
      expect(parseCues('WEBVTT\n\n01:02.250 --> 01:03.000 align:start\nHi\n'), [
        (
          start: const Duration(minutes: 1, seconds: 2, milliseconds: 250),
          end: const Duration(minutes: 1, seconds: 3),
        ),
      ]);
      expect(
        parseCues(
          '[Events]\nFormat: Layer, Start, End, Style, Text\n'
          'Dialogue: 0,0:00:07.25,0:00:09.00,Default,,0,0,0,,Bonjour, toi\n'
          'Comment: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,,Note',
        ),
        [
          (
            start: const Duration(seconds: 7, milliseconds: 250),
            end: const Duration(seconds: 9),
          ),
        ],
      );
    });

    test('skips lines with no length', () {
      expect(parseCues('1\n00:00:05,000 --> 00:00:05,000\nx\n'), isEmpty);
    });
  });

  group('retimeSubtitles', () {
    Duration later(Duration t) => t + const Duration(seconds: 90);

    test('changes only the times, in each format', () {
      expect(
        retimeSubtitles(
          '1\r\n00:00:01,000 --> 00:00:02,500\r\n<i>Hi</i> 00:00:03,000\r\n',
          later,
        ),
        '1\r\n00:01:31,000 --> 00:01:32,500\r\n<i>Hi</i> 00:00:03,000\r\n',
      );
      expect(
        retimeSubtitles('00:00:01.000 --> 00:00:02.000 line:90%', later),
        '00:01:31.000 --> 00:01:32.000 line:90%',
      );
      expect(
        retimeSubtitles(
          'Dialogue: 0,0:00:07.25,0:00:09.00,Default,,0,0,0,,Hi, 0:00:01.00',
          later,
        ),
        'Dialogue: 0,0:01:37.25,0:01:39.00,Default,,0,0,0,,Hi, 0:00:01.00',
      );
    });

    test('a time moved before the start becomes 0', () {
      expect(
        retimeSubtitles(
          '00:00:01,000 --> 00:00:02,000',
          (t) => t - const Duration(seconds: 5),
        ),
        '00:00:00,000 --> 00:00:00,000',
      );
    });
  });

  group('SpeechDetector', () {
    test('marks the loud stretches, whatever the chunk sizes', () {
      final bytes = _sound(lines, length);
      final whole = SpeechDetector()..addBytes(bytes);
      final pieces = SpeechDetector();
      for (var i = 0; i < bytes.length; i += 4097) {
        pieces.addBytes(bytes.sublist(i, math.min(i + 4097, bytes.length)));
      }
      expect(pieces.speech(), whole.speech());
      expect(
        speechOverlap(whole.speech(), [
          for (final (a, b) in lines)
            (
              start: Duration(milliseconds: (a * 1000).round()),
              end: Duration(milliseconds: (b * 1000).round()),
            ),
        ], (t) => t),
        greaterThan(0.95),
      );
    });
  });

  group('alignCues', () {
    final speech = _flags(lines, length);

    test('finds a shift each way', () {
      for (final shift in [-7.3, 0.0, 4.7, 95.0]) {
        final a = alignCues(speech, parseCues(srtOf(lines, shift: shift)));
        expect(a.ratio, 1);
        expect(
          (a.offset.inMilliseconds + shift * 1000).abs(),
          lessThanOrEqualTo(20),
          reason: '$shift s',
        );
        expect(a.confident, isTrue);
      }
    });

    test('finds a frame rate mismatch', () {
      const ratio = 25 / 23.976;
      final cues = parseCues(
        srtOf([for (final (a, b) in lines) (a / ratio - 3, b / ratio - 3)]),
      );
      final a = alignCues(speech, cues);
      expect(a.ratio, closeTo(ratio, 1e-9));
      expect(a.confident, isTrue);
      final first = a.apply(cues.first.start).inMilliseconds;
      expect((first - lines.first.$1 * 1000).abs(), lessThanOrEqualTo(40));
    });

    test('is not sure of subtitles from another film', () {
      final a = alignCues(speech, parseCues(srtOf(talk(12))));
      expect(a.confident, isFalse);
    });
  });

  group('SubtitleText', () {
    test('keeps UTF-8, its byte order mark and Latin-1 as they were', () {
      final utf = utf8.encode('Ça va');
      expect(SubtitleText.decode(utf).encode('Ça va'), utf);
      final bom = [0xEF, 0xBB, 0xBF, ...utf];
      expect(SubtitleText.decode(bom).text, 'Ça va');
      expect(SubtitleText.decode(bom).encode('Ça va'), bom);
      final cp1252 = latin1.encode('Ça va');
      expect(SubtitleText.decode(cp1252).text, 'Ça va');
      expect(SubtitleText.decode(cp1252).encode('Ça va'), cp1252);
    });
  });

  // The whole quick sync with the real ffmpeg reading a real sound file.
  group('real ffmpeg', () {
    final tools = ToolLocator.forCurrentProcess();
    final ffmpeg = tools.locate(BundledTool.ffmpeg);
    test(
      'subtitles 3.4 s late come back to the speech',
      () async {
        final dir = Directory.systemTemp.createTempSync('lume_audio_sync_');
        addTearDown(() => dir.deleteSync(recursive: true));
        final wav = p.join(dir.path, 'scene.wav');
        final data = _sound(lines, length);
        final header = ByteData(44)
          ..setUint32(0, 0x52494646) // RIFF
          ..setUint32(4, 36 + data.length, Endian.little)
          ..setUint32(8, 0x57415645) // WAVE
          ..setUint32(12, 0x666d7420) // fmt
          ..setUint32(16, 16, Endian.little)
          ..setUint16(20, 1, Endian.little)
          ..setUint16(22, 1, Endian.little)
          ..setUint32(24, 8000, Endian.little)
          ..setUint32(28, 16000, Endian.little)
          ..setUint16(32, 2, Endian.little)
          ..setUint16(34, 16, Endian.little)
          ..setUint32(36, 0x64617461) // data
          ..setUint32(40, data.length, Endian.little);
        File(wav).writeAsBytesSync([...header.buffer.asUint8List(), ...data]);
        final sub = p.join(dir.path, 'scene.srt');
        File(sub).writeAsStringSync(srtOf(lines, shift: 3.4));

        final result = await SyncService(tools: tools)
            .sync(
              video: wav,
              input: SyncFile(sub),
              mode: SyncMode.quick,
              outDir: Directory(p.join(dir.path, 'out')),
            )
            .result;
        final outcome = (result as Success<SyncOutcome, LumeError>).value;
        expect(
          (outcome.shift!.inMilliseconds + 3400).abs(),
          lessThanOrEqualTo(50),
        );
      },
      // Real ffmpeg: a slow, busy CI or laptop needs more than 30 s.
      timeout: const Timeout(Duration(minutes: 3)),
      skip: ffmpeg == null ? 'ffmpeg is not on PATH' : null,
    );
  });
}
