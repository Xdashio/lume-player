import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/services/audio_sync.dart';
import 'package:lume/services/sync_service.dart';
import 'package:lume/services/tool_locator.dart';
import 'package:path/path.dart' as p;

import 'support/fake_sync_tools.dart';
import 'support/talk.dart';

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

  group('SyncService quick sync', () {
    final lines = talk(1);
    late String late2;

    setUp(() {
      // The subtitles show every line 2 s after it is spoken.
      tools.speechAt(lines, length: lines.last.$2 + 10);
      late2 = p.join(work.path, 'Movie.late.srt');
      File(late2).writeAsStringSync(srtOf(lines, shift: 2));
    });

    test('moves the lines onto the speech without alass', () async {
      final quick = SyncService(tools: tools.locatorWithout('alass-cli'));
      final result = await run(SyncFile(late2), using: quick);
      final outcome = (result as Success<SyncOutcome, LumeError>).value;
      expect(outcome.path, p.join(out.path, 'Movie.late.synced.srt'));
      expect(
        (outcome.shift! + const Duration(seconds: 2)).inMilliseconds.abs(),
        lessThanOrEqualTo(50),
      );
      final synced = parseCues(File(outcome.path).readAsStringSync());
      for (final (i, cue) in synced.indexed) {
        final error = cue.start.inMilliseconds - lines[i].$1 * 1000;
        expect(error.abs(), lessThanOrEqualTo(50), reason: 'line ${i + 1}');
      }
      // Text and numbering are kept.
      expect(File(outcome.path).readAsStringSync(), contains('\nLine 7\n'));

      final call = tools.calls.single;
      expect(call['tool'], 'ffmpeg');
      final args = (call['args'] as List).cast<String>();
      expect(args, containsAllInOrder(['-i', video, '-map', '0:a:0?']));
      expect(args, containsAllInOrder(['-ac', '1']));
      expect(args.last, 'pipe:1');
      expect(out.listSync().map((e) => p.basename(e.path)), [
        'Movie.late.synced.srt',
      ]);
    });

    test('reports its stages and how much sound it has read', () async {
      final length = lines.last.$2 + 10;
      tools.probe(duration: length);
      final seen = <SyncProgress>[];
      final log = <String>[];
      final job = SyncService(tools: tools.locator, log: log.add).sync(
        video: video,
        input: SyncFile(late2),
        mode: SyncMode.quick,
        outDir: out,
        onProgress: seen.add,
      );
      final outcome =
          (await job.result as Success<SyncOutcome, LumeError>).value;
      expect(outcome.ratio, 1);
      expect(outcome.stretched, isFalse);
      expect(seen.first.stage, SyncStage.preparing);
      expect(seen.last.stage, SyncStage.matching);
      final read = [
        for (final s in seen)
          if (s.stage == SyncStage.reading && s.fraction != null) s.fraction!,
      ];
      expect(read, isNotEmpty);
      expect(read, orderedEquals([...read]..sort()));
      expect(read.last, closeTo(1, 0.01));
      // One line per stage, so a sync that goes wrong can be looked into.
      expect(log.first, startsWith('start quick sync: video Movie.mkv'));
      expect(log, contains(startsWith('quick sync: sound has 2 channels')));
      expect(log, contains(startsWith('quick sync: read ')));
      expect(log.last, startsWith('quick sync done in '));
    });

    test('a frame rate fix is reported as a stretch', () async {
      const ratio = 25 / 23.976;
      final spans = talk(5, count: 120);
      tools.speechAt(spans, length: spans.last.$2 + 10);
      final pal = p.join(work.path, 'Movie.pal.srt');
      File(pal).writeAsStringSync(
        srtOf([for (final (a, b) in spans) (a / ratio, b / ratio)]),
      );
      final outcome =
          (await run(SyncFile(pal)) as Success<SyncOutcome, LumeError>).value;
      expect(outcome.ratio, closeTo(ratio, 1e-9));
      expect(outcome.stretched, isTrue);
      final synced = parseCues(File(outcome.path).readAsStringSync());
      expect(
        (synced.last.start.inMilliseconds - spans.last.$1 * 1000).abs(),
        lessThanOrEqualTo(60),
      );
    });

    test('listens to the audio track that is playing', () async {
      final job = service().sync(
        video: video,
        input: SyncFile(late2),
        mode: SyncMode.quick,
        outDir: out,
        audioTrack: 1,
      );
      expect(await job.result, isA<Success<SyncOutcome, LumeError>>());
      final args = (tools.calls.single['args'] as List).cast<String>();
      expect(args, containsAllInOrder(['-map', '0:a:1?']));
    });

    test('reads the centre channel of surround sound', () async {
      tools.probe(channels: 6);
      expect(
        await run(SyncFile(late2)),
        isA<Success<SyncOutcome, LumeError>>(),
      );
      final args = (tools.calls.single['args'] as List).cast<String>();
      expect(args, isNot(contains('-ac')));
      expect(
        args[args.indexOf('-af') + 1],
        'atrim=start=0.000000,pan=mono|c0=FC,highpass=f=250,lowpass=f=3400,'
        'aresample=8000,asetnsamples=n=16000:p=0',
      );
    });

    test('reads the front channels when the centre has no speech', () async {
      tools
        ..probe(channels: 6)
        ..speechAt(lines, length: lines.last.$2 + 10, centre: false);
      final log = <String>[];
      final result = await run(
        SyncFile(late2),
        using: SyncService(tools: tools.locator, log: log.add),
      );
      final outcome = (result as Success<SyncOutcome, LumeError>).value;
      expect(
        (outcome.shift! + const Duration(seconds: 2)).inMilliseconds.abs(),
        lessThanOrEqualTo(50),
      );
      expect(log, contains(contains('reading the front channels')));
      final reads = [
        for (final call in tools.calls) (call['args'] as List).cast<String>(),
      ];
      expect(reads, hasLength(2));
      expect(reads.last[reads.last.indexOf('-af') + 1], contains('0.4*FL'));
    });

    test('starts the sound at the 0:00 the player shows', () async {
      // MPEG-TS: the file's clock starts at 1.4 s and its sound at 1.9 s,
      // so what ffmpeg hands over begins 0.5 s into the film.
      tools
        ..probe(audioStart: 1.9, fileStart: 1.4)
        ..speechAt([
          for (final (a, b) in lines) (a - 0.5, b - 0.5),
        ], length: lines.last.$2 + 10);
      final result = await run(SyncFile(late2));
      final outcome = (result as Success<SyncOutcome, LumeError>).value;
      expect(
        (outcome.shift! + const Duration(seconds: 2)).inMilliseconds.abs(),
        lessThanOrEqualTo(50),
      );
      final args = (tools.calls.single['args'] as List).cast<String>();
      expect(args.indexOf('-copyts'), lessThan(args.indexOf('-i')));
      expect(
        args[args.indexOf('-af') + 1],
        startsWith('atrim=start=1.400000,'),
      );
    });

    test('fixes a subtitle made for 25 fps on a 23.976 fps video', () async {
      final fast = p.join(work.path, 'Movie.pal.srt');
      // Each time t shows at t × 23.976/25 + 1 s.
      File(fast).writeAsStringSync(
        srtOf([for (final (a, b) in lines) (a * 0.95904 + 1, b * 0.95904 + 1)]),
      );
      final result = await run(SyncFile(fast));
      final outcome = (result as Success<SyncOutcome, LumeError>).value;
      final synced = parseCues(File(outcome.path).readAsStringSync());
      for (final (i, cue) in synced.indexed) {
        final error = cue.start.inMilliseconds - lines[i].$1 * 1000;
        expect(error.abs(), lessThanOrEqualTo(60), reason: 'line ${i + 1}');
      }
    });

    test('refuses subtitles that match none of the speech', () async {
      final other = p.join(work.path, 'Other.srt');
      File(other).writeAsStringSync(srtOf(talk(99)));
      final result = await run(SyncFile(other));
      final error = (result as Failure<SyncOutcome, LumeError>).error;
      expect(error.code, LumeErrorCode.syncFailed);
      expect(error.cause, isA<SyncNoMatch>());
      expect(out.listSync(), isEmpty);
    });

    test('writes a Windows-1252 file back as it was, BOMs too', () async {
      final latin = p.join(work.path, 'Film.fr.srt');
      final text = srtOf(lines, shift: 2).replaceAll('Line 3', 'Déjà vu');
      File(latin).writeAsBytesSync(latin1.encode(text));
      final result = await run(SyncFile(latin));
      final path = (result as Success<SyncOutcome, LumeError>).value.path;
      final bytes = File(path).readAsBytesSync();
      expect(latin1.decode(bytes), contains('Déjà vu'));
      expect(() => utf8.decode(bytes), throwsFormatException);

      final bom = p.join(work.path, 'Film.en.srt');
      File(bom).writeAsBytesSync([
        0xEF,
        0xBB,
        0xBF,
        ...utf8.encode(srtOf(lines, shift: 2)),
      ]);
      final again = await run(SyncFile(bom));
      final withBom = File(
        (again as Success<SyncOutcome, LumeError>).value.path,
      ).readAsBytesSync();
      expect(withBom.take(3), [0xEF, 0xBB, 0xBF]);
      expect(withBom[3], isNot(0xEF));
    });

    test('embedded subtitles are taken out, then matched', () async {
      tools.embeddedSubtitles(srtOf(lines, shift: 2));
      final result = await run(const SyncEmbedded(3));
      final outcome = (result as Success<SyncOutcome, LumeError>).value;
      expect(outcome.path, p.join(out.path, 'Movie.synced.srt'));
      expect(
        (outcome.shift! + const Duration(seconds: 2)).inMilliseconds.abs(),
        lessThanOrEqualTo(50),
      );
      final [extract, sound] = tools.calls;
      expect(extract['args'] as List, containsAllInOrder(['-map', '0:3']));
      expect((sound['args'] as List).last, 'pipe:1');
    });

    test('two lines are too few to trust', () async {
      final result = await run(const SyncEmbedded(3));
      final error = (result as Failure<SyncOutcome, LumeError>).error;
      expect(error.cause, isA<SyncNoMatch>());
      expect(out.listSync(), isEmpty);
    });

    test('needs ffmpeg', () async {
      final missing = SyncService(tools: tools.locatorWithout('ffmpeg'));
      final result = await run(SyncFile(late2), using: missing);
      final error = (result as Failure<SyncOutcome, LumeError>).error;
      expect(error.code, LumeErrorCode.toolMissing);
      expect(error.message, contains('ffmpeg'));
    });

    test('cancel stops ffmpeg at once', () async {
      tools.setMode('hang');
      final job = service().sync(
        video: video,
        input: SyncFile(late2),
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
  }, skip: Platform.isWindows ? 'stand-in tools are POSIX scripts' : null);

  group('SyncService deep sync', () {
    test('runs alass with splits on and the tool paths', () async {
      final result = await run(SyncFile(sub), mode: SyncMode.deep);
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
      expect(args, hasLength(3));
      expect(args[0], video);
      expect(args[1], sub);
      expect(args, isNot(contains('--no-splits')));
      expect(call['ffmpeg'], endsWith('/app/tools/ffmpeg'));
      expect(call['ffprobe'], endsWith('/app/tools/ffprobe'));
      // Only the synced file is left in the folder.
      expect(out.listSync().map((e) => p.basename(e.path)), [
        'Movie.en.synced.srt',
      ]);
    });

    test('embedded subtitles are taken out with ffmpeg first', () async {
      final result = await run(const SyncEmbedded(3), mode: SyncMode.deep);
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
      final first = await run(SyncFile(sub), mode: SyncMode.deep);
      final path = (first as Success<SyncOutcome, LumeError>).value.path;
      final second = await run(SyncFile(path), mode: SyncMode.deep);
      final again = (second as Success<SyncOutcome, LumeError>).value;
      expect(again.path, path);
      expect(
        firstCueStart(File(path).readAsStringSync()),
        const Duration(seconds: 8),
      );
    });

    test('a failing alass gives syncFailed with its last lines', () async {
      tools.setMode('fail');
      final result = await run(SyncFile(sub), mode: SyncMode.deep);
      final error = (result as Failure<SyncOutcome, LumeError>).error;
      expect(error.code, LumeErrorCode.syncFailed);
      expect(error.message, contains('no audio stream found'));
      expect(out.listSync(), isEmpty);
    });

    test('alass that writes nothing is a failure', () async {
      tools.setMode('nooutput');
      final result = await run(SyncFile(sub), mode: SyncMode.deep);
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
        mode: SyncMode.deep,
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
        mode: SyncMode.deep,
        using: service(timeout: const Duration(milliseconds: 800)),
      );
      final error = (result as Failure<SyncOutcome, LumeError>).error;
      expect(error.code, LumeErrorCode.syncFailed);
      expect(error.cause, isA<TimeoutException>());
    });

    test('a missing tool is reported before anything runs', () async {
      final missing = SyncService(tools: tools.locatorWithout('ffprobe'));
      final result = await run(
        SyncFile(sub),
        mode: SyncMode.deep,
        using: missing,
      );
      final error = (result as Failure<SyncOutcome, LumeError>).error;
      expect(error.code, LumeErrorCode.toolMissing);
      expect(error.message, contains('ffprobe'));
      expect(tools.calls, isEmpty);
    });

    test('a subtitle file that is gone is fileNotFound', () async {
      final result = await run(
        SyncFile(p.join(work.path, 'nope.srt')),
        mode: SyncMode.deep,
      );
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
              mode: SyncMode.deep,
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
