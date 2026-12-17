import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/services/audio_sync.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/subtitle_service.dart' show appSubtitlesDir;
import 'package:lume/services/tool_locator.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sync_service.g.dart';

/// Longest a sync may run before it is stopped (docs/05 — SyncService).
/// Reading the sound of a long film on a slow laptop takes minutes.
const syncTimeout = Duration(minutes: 10);

/// Quick sync matches the subtitles to the speech in Lume itself (one
/// shift for the whole file, plus a frame rate fix: [alignCues]). Deep
/// sync runs alass, which also finds cuts such as ad breaks (docs/05).
enum SyncMode { quick, deep }

/// Cause of a quick sync failure where the subtitles never lined up with
/// the speech: most often they belong to another cut of the film.
@immutable
class SyncNoMatch {
  const SyncNoMatch(this.alignment);

  final Alignment alignment;

  @override
  String toString() => 'SyncNoMatch($alignment)';
}

/// The subtitles to line up with the audio.
sealed class SyncInput {
  const SyncInput();
}

/// A subtitle file on disk (uploaded, downloaded, a sidecar).
final class SyncFile extends SyncInput {
  const SyncFile(this.path);

  final String path;
}

/// A text subtitle stream inside the video, by ffmpeg stream index.
final class SyncEmbedded extends SyncInput {
  const SyncEmbedded(this.ffIndex);

  final int ffIndex;
}

/// A finished sync: the new file and how far its first line moved.
@immutable
class SyncOutcome {
  const SyncOutcome({required this.path, required this.shift});

  final String path;

  /// New first cue start minus the old one (positive: later). Null when
  /// either file has no cue to compare.
  final Duration? shift;
}

/// A sync under way. [cancel] stops it and its result becomes a
/// [LumeErrorCode.cancelled] failure.
class SyncJob {
  SyncJob._(this.result, this._cancel);

  final Future<Result<SyncOutcome, LumeError>> result;
  final void Function() _cancel;

  void cancel() => _cancel();
}

/// Starts a process; [Process.start] outside tests.
typedef ProcessStarter = Future<Process> Function(
  String executable,
  List<String> arguments, {
  Map<String, String>? environment,
});

Future<Process> _startProcess(
  String executable,
  List<String> arguments, {
  Map<String, String>? environment,
}) => Process.start(executable, arguments, environment: environment);

/// Lines subtitles up with a video's audio with alass (docs/05 —
/// SyncService flow, ADR 0003). Embedded text subtitles are first taken
/// out with ffmpeg. The synced file is written to the given folder as
/// `<name>.synced.<ext>`.
class SyncService {
  SyncService({
    required this._tools,
    this._start = _startProcess,
    this._timeout = syncTimeout,
    this._log = _noLog,
  });

  final ToolLocator _tools;
  final ProcessStarter _start;
  final Duration _timeout;
  final void Function(String message) _log;

  static void _noLog(String _) {}

  /// Starts syncing [input] to [video]'s audio, writing into [outDir].
  /// [audioTrack] is the video's audio stream to listen to, counted from 0
  /// among its audio streams (the first when null).
  SyncJob sync({
    required String video,
    required SyncInput input,
    required SyncMode mode,
    required Directory outDir,
    int? audioTrack,
  }) {
    final run = _Run();
    final result = _sync(run, video, input, mode, outDir, audioTrack);
    return SyncJob._(result, run.cancel);
  }

  Future<Result<SyncOutcome, LumeError>> _sync(
    _Run run,
    String video,
    SyncInput input,
    SyncMode mode,
    Directory outDir,
    int? audioTrack,
  ) async {
    // Quick sync needs only ffmpeg; Deep sync runs alass, which calls
    // ffmpeg and ffprobe itself.
    final alass = _tools.locate(BundledTool.alass);
    if (mode == SyncMode.deep && alass == null) return _missing('alass-cli');
    final ffmpeg = _tools.locate(BundledTool.ffmpeg);
    if (ffmpeg == null) return _missing('ffmpeg');
    final ffprobe = _tools.locate(BundledTool.ffprobe);
    if (mode == SyncMode.deep && ffprobe == null) return _missing('ffprobe');

    final deadline = DateTime.now().add(_timeout);
    final temps = <File>[];
    try {
      await outDir.create(recursive: true);

      // Embedded text subtitles: take the stream out first.
      final String source;
      switch (input) {
        case SyncFile(:final path):
          if (!File(path).existsSync()) {
            return Result.failure(
              LumeError(
                code: LumeErrorCode.fileNotFound,
                message: 'Subtitle file not found: $path',
              ),
            );
          }
          source = path;
        case SyncEmbedded(:final ffIndex):
          final extracted = File(
            p.join(outDir.path, '.lume-embedded-$ffIndex.srt'),
          );
          temps.add(extracted);
          final failure = await _runTool(run, ffmpeg.path, [
            '-y',
            '-nostdin',
            '-loglevel',
            'error',
            '-i',
            video,
            '-map',
            '0:$ffIndex',
            '-c:s',
            'srt',
            extracted.path,
          ], deadline: deadline);
          if (failure != null) return Result.failure(failure);
          source = extracted.path;
      }

      final ext = input is SyncEmbedded
          ? '.srt'
          : p.extension(source).toLowerCase();
      final stem = switch (input) {
        SyncFile(:final path) => _syncedStem(p.basenameWithoutExtension(path)),
        SyncEmbedded() => p.basenameWithoutExtension(video),
      };
      final target = File(p.join(outDir.path, '$stem.synced$ext'));
      // alass writes to a scratch file that then replaces the target, so a
      // file synced again is never read and written at once.
      final written = File(p.join(outDir.path, '.lume-sync-out$ext'));
      temps.add(written);

      if (mode == SyncMode.quick) {
        final failure = await _quickSync(
          run,
          ffmpeg: ffmpeg.path,
          ffprobe: ffprobe?.path,
          video: video,
          audioTrack: audioTrack,
          source: File(source),
          written: written,
          deadline: deadline,
        );
        if (failure != null) return Result.failure(failure);
      } else {
        final failure = await _runTool(
          run,
          alass!.path,
          [video, source, written.path],
          environment: _tools.alassEnvironment(),
          deadline: deadline,
        );
        if (failure != null) return Result.failure(failure);
      }
      if (!written.existsSync()) {
        return const Result.failure(
          LumeError(
            code: LumeErrorCode.syncFailed,
            message: 'alass finished without writing a file.',
          ),
        );
      }

      final before = firstCueStart(await _readText(File(source)));
      final after = firstCueStart(await _readText(written));
      if (target.existsSync()) await target.delete();
      await written.rename(target.path);
      return Result.success(
        SyncOutcome(
          path: target.path,
          shift: before == null || after == null ? null : after - before,
        ),
      );
    } on FileSystemException catch (e) {
      return Result.failure(
        LumeError(code: LumeErrorCode.syncFailed, message: e.message, cause: e),
      );
    } finally {
      for (final file in temps) {
        try {
          if (file.existsSync()) file.deleteSync();
        } on FileSystemException {
          // Left behind; harmless.
        }
      }
    }
  }

  /// Quick sync: finds where the speech is in [video]'s sound, slides
  /// [source]'s lines onto it and writes the result to [written]. Null
  /// when it worked.
  Future<LumeError?> _quickSync(
    _Run run, {
    required String ffmpeg,
    required String? ffprobe,
    required String video,
    required int? audioTrack,
    required File source,
    required File written,
    required DateTime deadline,
  }) async {
    final watch = Stopwatch()..start();
    final raw = await source.readAsBytes();
    final file = SubtitleText.decode(raw);
    final cues = parseCues(file.text);
    if (cues.isEmpty) {
      return const LumeError(
        code: LumeErrorCode.syncFailed,
        message: 'The subtitle file has no timed lines.',
      );
    }

    // Films mix their dialogue into the centre channel: listen to it
    // alone when there is one, away from the music and effects.
    final probe = ffprobe == null
        ? const _AudioProbe()
        : await _probeAudio(run, ffprobe, video, audioTrack, deadline);
    // The player's 0:00 is the file's start time when that is above 0
    // (MPEG-TS starts at 1.4 s, say); sound that begins after it shifts
    // the whole match by the gap.
    final from = math.max(probe.fileStart ?? 0, 0).toDouble();
    final gap = math.max((probe.audioStart ?? from) - from, 0).toDouble();
    final detector = SpeechDetector();
    final failure = await _runTool(
      run,
      ffmpeg,
      speechAudioArgs(
        video,
        audioIndex: audioTrack,
        centreOnly: (probe.channels ?? 0) >= 6,
        from: from,
      ),
      deadline: deadline,
      onStdout: detector.addBytes,
    );
    if (failure != null) return failure;
    if (detector.windows == 0) {
      return const LumeError(
        code: LumeErrorCode.syncFailed,
        message: 'The video has no sound to sync to.',
      );
    }
    final speech = detector.speech();
    final heard = watch.elapsed;

    // The search takes a second or so on a long film: off the UI thread.
    final found = await Isolate.run(() => alignCues(speech, cues));
    final alignment = gap == 0
        ? found
        : found.shiftedBy(Duration(microseconds: (gap * 1e6).round()));
    if (run.cancelled) return _cancelled;
    _log(
      'quick sync: ${cues.length} lines, ${speech.length ~/ 100} s of sound '
      '(${probe.channels ?? '?'} channels, sound from ${from}s, gap ${gap}s, '
      'read in ${heard.inSeconds} s, '
      'matched in ${(watch.elapsed - heard).inMilliseconds} ms): $alignment',
    );
    if (!alignment.confident) {
      return LumeError(
        code: LumeErrorCode.syncFailed,
        message: "The subtitles don't match the speech in this video.",
        cause: SyncNoMatch(alignment),
      );
    }
    await written.writeAsBytes(
      file.encode(retimeSubtitles(file.text, alignment.apply)),
      flush: true,
    );
    return null;
  }

  /// The channel count and start of [video]'s audio stream, and the
  /// file's start time; each null when unknown.
  Future<_AudioProbe> _probeAudio(
    _Run run,
    String ffprobe,
    String video,
    int? audioTrack,
    DateTime deadline,
  ) async {
    final out = BytesBuilder(copy: false);
    final failure = await _runTool(
      run,
      ffprobe,
      [
        '-v',
        'error',
        '-select_streams',
        'a:${audioTrack ?? 0}',
        '-show_entries',
        'stream=channels,start_time:format=start_time',
        '-of',
        'json',
        video,
      ],
      deadline: deadline,
      onStdout: out.add,
    );
    if (failure != null) return const _AudioProbe();
    return _AudioProbe.parse(
      utf8.decode(out.takeBytes(), allowMalformed: true),
    );
  }

  /// Runs one tool to the end; null when it exited 0. [onStdout] gets its
  /// output as it comes.
  Future<LumeError?> _runTool(
    _Run run,
    String executable,
    List<String> args, {
    required DateTime deadline,
    Map<String, String>? environment,
    void Function(List<int> bytes)? onStdout,
  }) async {
    if (run.cancelled) return _cancelled;
    final Process process;
    try {
      process = await _start(executable, args, environment: environment);
    } on ProcessException catch (e) {
      return LumeError(
        code: LumeErrorCode.syncFailed,
        message: '${p.basename(executable)} could not start: ${e.message}',
        cause: e,
      );
    }
    run.process = process;
    if (run.cancelled) process.kill();

    final err = StringBuffer();
    final drained = Future.wait<void>([
      if (onStdout == null)
        process.stdout.drain<void>()
      else
        process.stdout.forEach(onStdout),
      process.stderr.transform(utf8.decoder).forEach(err.write),
    ]).catchError((Object _) => <void>[]);
    final left = deadline.difference(DateTime.now());
    var timedOut = false;
    final timer = Timer(left.isNegative ? Duration.zero : left, () {
      timedOut = true;
      process.kill();
    });
    final code = await process.exitCode;
    timer.cancel();
    run.process = null;
    // Output still in the pipe when the tool exits is read before going on.
    await drained.timeout(
      Duration(seconds: onStdout == null ? 2 : 10),
      onTimeout: () => [],
    );

    if (run.cancelled) return _cancelled;
    if (timedOut) {
      return LumeError(
        code: LumeErrorCode.syncFailed,
        message: 'Sync took longer than ${_timeout.inMinutes} minutes.',
        cause: TimeoutException('sync', _timeout),
      );
    }
    if (code != 0) {
      return LumeError(
        code: LumeErrorCode.syncFailed,
        message: '${p.basename(executable)} exited with $code: ${_tail(err)}',
      );
    }
    return null;
  }

  static const _cancelled = LumeError(
    code: LumeErrorCode.cancelled,
    message: 'Sync cancelled.',
  );

  static Result<SyncOutcome, LumeError> _missing(String tool) => Result.failure(
    LumeError(
      code: LumeErrorCode.toolMissing,
      message: '$tool was not found next to Lume or on PATH.',
    ),
  );

  static String _tail(StringBuffer text) {
    final lines = text
        .toString()
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();
    return lines.length <= 3
        ? lines.join(' ')
        : lines.sublist(lines.length - 3).join(' ');
  }

  static Future<String> _readText(File file) async =>
      utf8.decode(await file.readAsBytes(), allowMalformed: true);

  /// `movie.synced` → `movie`, so syncing again keeps one `.synced`.
  static String _syncedStem(String stem) =>
      stem.endsWith('.synced') ? stem.substring(0, stem.length - 7) : stem;
}

/// What ffprobe said about the sound.
@immutable
class _AudioProbe {
  const _AudioProbe({this.channels, this.audioStart, this.fileStart});

  factory _AudioProbe.parse(String json) {
    try {
      final data = jsonDecode(json);
      if (data is! Map) return const _AudioProbe();
      final streams = data['streams'];
      final stream = streams is List && streams.isNotEmpty
          ? streams.first
          : null;
      final format = data['format'];
      double? seconds(Object? v) => double.tryParse('${v ?? ''}');
      return _AudioProbe(
        channels: stream is Map ? int.tryParse('${stream['channels']}') : null,
        audioStart: stream is Map ? seconds(stream['start_time']) : null,
        fileStart: format is Map ? seconds(format['start_time']) : null,
      );
    } on FormatException {
      return const _AudioProbe();
    }
  }

  final int? channels;
  final double? audioStart;
  final double? fileStart;
}

class _Run {
  bool cancelled = false;
  Process? process;

  void cancel() {
    cancelled = true;
    process?.kill();
  }
}

final _arrowTime = RegExp(r'(\d+):(\d{2}):(\d{2})[,.](\d{1,3})\s*-->');
final _assTime = RegExp(
  r'^Dialogue:\s*[^,]*,\s*(\d+):(\d{2}):(\d{2})\.(\d{1,3})',
);

/// Start of the earliest cue in an SRT, WebVTT or ASS/SSA [text], or null.
Duration? firstCueStart(String text) {
  Duration? first;
  for (final line in const LineSplitter().convert(text)) {
    final match =
        _arrowTime.firstMatch(line) ?? _assTime.firstMatch(line.trimLeft());
    if (match == null) continue;
    final time = Duration(
      hours: int.parse(match.group(1)!),
      minutes: int.parse(match.group(2)!),
      seconds: int.parse(match.group(3)!),
      // ASS counts centiseconds, SRT and WebVTT milliseconds.
      milliseconds: int.parse(match.group(4)!.padRight(3, '0')),
    );
    if (first == null || time < first) first = time;
  }
  return first;
}

/// Sync service for the running app. Each quick sync logs how it matched,
/// so a sync that goes wrong can be looked into.
@Riverpod(keepAlive: true)
SyncService syncService(Ref ref) {
  final log = ref.watch(loggingServiceProvider);
  return SyncService(
    tools: ref.watch(toolLocatorProvider),
    log: (message) => unawaited(log.info('sync', message)),
  );
}

/// Where synced files of a video go: `<appSupport>/subtitles/<mediaKey>/`
/// (docs/02 — Persistence locations).
Future<Directory> syncedSubtitlesDir(String mediaKey) async =>
    Directory(p.join((await appSubtitlesDir()).path, mediaKey));
