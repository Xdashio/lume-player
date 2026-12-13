import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/services/sync_service.dart';
import 'package:lume/services/tool_locator.dart';
import 'package:path/path.dart' as p;

import 'support/fake_sync_tools.dart';

const _srt = '''
1
00:00:12,000 --> 00:00:14,000
First

2
00:00:20,500 --> 00:00:22,000
Second
''';

void main() {
  late FakeSyncTools tools;
  late Directory work;
  late Directory out;
  late String video;
  late String sub;

  setUp(() async {
    tools = await FakeSyncTools.create();
    work = Directory.systemTemp.createTempSync('lume_sync_');
    out = Directory(p.join(work.path, 'out'));
    video = p.join(work.path, 'Movie.mkv');
    File(video).writeAsStringSync('video');
    sub = p.join(work.path, 'Movie.en.srt');
    File(sub).writeAsStringSync(_srt);
  });

  tearDown(() {
    tools.dispose();
    work.deleteSync(recursive: true);
  });

  SyncService service({Duration timeout = syncTimeout}) =>
      SyncService(tools: tools.locator, timeout: timeout);

  Future<Result<SyncOutcome, LumeError>> run(
    SyncInput input, {
    SyncMode mode = SyncMode.quick,
    SyncService? using,
  }) => (using ?? service())
      .sync(video: video, input: input, mode: mode, outDir: out)
      .result;

  group('SyncService', () {
    test('quick sync runs alass with --no-splits and the tool paths', () async {
      final result = await run(SyncFile(sub));
      final outcome = (result as Success<SyncOutcome, LumeError>).value;
      expect(outcome.path, p.join(out.path, 'Movie.en.synced.srt'));
      expect(outcome.shift, const Duration(seconds: -2));
      expect(
        firstCueStart(File(outcome.path).readAsStringSync()),
        const Duration(seconds: 10),
      );

      final call = tools.calls.single;
      expect(call['tool'], 'alass');
      final args = (call['args'] as List).cast<String>();
      expect(args[0], video);
      expect(args[1], sub);
      expect(args.last, '--no-splits');
      expect(call['ffmpeg'], endsWith('/app/tools/ffmpeg'));
      expect(call['ffprobe'], endsWith('/app/tools/ffprobe'));
      // Only the synced file is left in the folder.
      expect(out.listSync().map((e) => p.basename(e.path)), [
        'Movie.en.synced.srt',
      ]);
    });

    test('deep sync leaves splits on', () async {
      await run(SyncFile(sub), mode: SyncMode.deep);
      final args = (tools.calls.single['args'] as List).cast<String>();
      expect(args, hasLength(3));
      expect(args, isNot(contains('--no-splits')));
    });

    test('embedded subtitles are taken out with ffmpeg first', () async {
      final result = await run(const SyncEmbedded(3));
      final outcome = (result as Success<SyncOutcome, LumeError>).value;
      expect(outcome.path, p.join(out.path, 'Movie.synced.srt'));
      expect(outcome.shift, const Duration(seconds: -2));

      final [ffmpeg, alass] = tools.calls;
      expect(ffmpeg['tool'], 'ffmpeg');
      final args = (ffmpeg['args'] as List).cast<String>();
      expect(args, containsAllInOrder(['-i', video, '-map', '0:3']));
      expect(args, containsAllInOrder(['-c:s', 'srt']));
      expect((alass['args'] as List)[1], args.last);
      // The extracted stream is not kept.
      expect(File(args.last).existsSync(), isFalse);
    });

    test('syncing a synced file again replaces it', () async {
      final first = await run(SyncFile(sub));
      final path = (first as Success<SyncOutcome, LumeError>).value.path;
      final second = await run(SyncFile(path));
      final again = (second as Success<SyncOutcome, LumeError>).value;
      expect(again.path, path);
      expect(
        firstCueStart(File(path).readAsStringSync()),
        const Duration(seconds: 8),
      );
    });

    test('a failing alass gives syncFailed with its last lines', () async {
      tools.setMode('fail');
      final result = await run(SyncFile(sub));
      final error = (result as Failure<SyncOutcome, LumeError>).error;
      expect(error.code, LumeErrorCode.syncFailed);
      expect(error.message, contains('no audio stream found'));
      expect(out.listSync(), isEmpty);
    });

    test('alass that writes nothing is a failure', () async {
      tools.setMode('nooutput');
      final result = await run(SyncFile(sub));
      expect(
        (result as Failure<SyncOutcome, LumeError>).error.code,
        LumeErrorCode.syncFailed,
      );
    });

    test('cancel stops alass at once', () async {
      tools.setMode('hang');
      final job = service().sync(
        video: video,
        input: SyncFile(sub),
        mode: SyncMode.quick,
        outDir: out,
      );
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final watch = Stopwatch()..start();
      job.cancel();
      final result = await job.result;
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
      expect(
        (result as Failure<SyncOutcome, LumeError>).error.code,
        LumeErrorCode.cancelled,
      );
    });

    test('a sync past the time limit is stopped', () async {
      tools.setMode('hang');
      final result = await run(
        SyncFile(sub),
        using: service(timeout: const Duration(milliseconds: 800)),
      );
      final error = (result as Failure<SyncOutcome, LumeError>).error;
      expect(error.code, LumeErrorCode.syncFailed);
      expect(error.cause, isA<TimeoutException>());
    });

    test('a missing tool is reported before anything runs', () async {
      final missing = SyncService(tools: tools.locatorWithout('ffprobe'));
      final result = await run(SyncFile(sub), using: missing);
      final error = (result as Failure<SyncOutcome, LumeError>).error;
      expect(error.code, LumeErrorCode.toolMissing);
      expect(error.message, contains('ffprobe'));
      expect(tools.calls, isEmpty);
    });

    test('a subtitle file that is gone is fileNotFound', () async {
      final result = await run(SyncFile(p.join(work.path, 'nope.srt')));
      expect(
        (result as Failure<SyncOutcome, LumeError>).error.code,
        LumeErrorCode.fileNotFound,
      );
    });
  }, skip: Platform.isWindows ? 'stand-in tools are POSIX scripts' : null);

  group('firstCueStart', () {
    test('SRT and WebVTT take the earliest start', () {
      expect(firstCueStart(_srt), const Duration(seconds: 12));
      expect(
        firstCueStart(
          'WEBVTT\n\n00:01:02.500 --> 00:01:04.000\nHi\n\n'
          '00:00:59.000 --> 00:01:00.000\nEarlier\n',
        ),
        const Duration(seconds: 59),
      );
    });

    test('ASS counts centiseconds and reads Dialogue lines only', () {
      expect(
        firstCueStart(
          '[Script Info]\nTimer: 100.0000\n[Events]\n'
          'Format: Layer, Start, End, Style, Text\n'
          'Dialogue: 0,0:00:07.25,0:00:09.00,Default,,0,0,0,,Bonjour',
        ),
        const Duration(seconds: 7, milliseconds: 250),
      );
    });

    test('no cue is null', () {
      expect(firstCueStart('nothing here'), isNull);
    });
  });

  // The real check from the P4-06 prompt: offset.srt is the English cues
  // moved +2 s, so alass should move them back to within ±0.2 s. Needs
  // alass-cli, ffmpeg and ffprobe on PATH (tools/fetch_tools.dart places
  // them in a build; add that tools folder to PATH to run this).
  group('real alass', () {
    final real = ToolLocator.forCurrentProcess();
    final missing = [
      for (final tool in BundledTool.values)
        if (real.locate(tool) == null) tool.name,
    ];
    test(
      'offset.srt (+2 s) comes back within 0.2 s',
      () async {
        final media = Directory.systemTemp.createTempSync('lume_media_');
        addTearDown(() => media.deleteSync(recursive: true));
        final made = await Process.run('bash', [
          'tools/make_test_media.sh',
          media.path,
        ]);
        expect(made.exitCode, 0, reason: '${made.stderr}');
        final offset = p.join(media.path, 'offset.srt');
        final before = firstCueStart(File(offset).readAsStringSync())!;

        final result = await SyncService(tools: real)
            .sync(
              video: p.join(media.path, 'multi.mkv'),
              input: SyncFile(offset),
              mode: SyncMode.quick,
              outDir: Directory(p.join(media.path, 'synced')),
            )
            .result;
        final outcome = (result as Success<SyncOutcome, LumeError>).value;
        final after = firstCueStart(File(outcome.path).readAsStringSync())!;
        final error = (after - before) + const Duration(seconds: 2);
        expect(error.inMilliseconds.abs(), lessThanOrEqualTo(200));
      },
      timeout: const Timeout(Duration(minutes: 4)),
      skip: missing.isEmpty ? null : 'not on PATH: ${missing.join(', ')}',
    );
  });
}
