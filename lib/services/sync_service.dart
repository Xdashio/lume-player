import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/services/subtitle_service.dart' show appSubtitlesDir;
import 'package:lume/services/tool_locator.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sync_service.g.dart';

/// Longest a sync may run before it is stopped (docs/05 — SyncService).
const syncTimeout = Duration(minutes: 3);

/// Quick sync keeps one shift for the whole file (`--no-splits`); Deep
/// sync also finds cuts such as ad breaks (docs/05).
enum SyncMode { quick, deep }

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
  });

  final ToolLocator _tools;
  final ProcessStarter _start;
  final Duration _timeout;

  /// Starts syncing [input] to [video]'s audio, writing into [outDir].
  SyncJob sync({
    required String video,
    required SyncInput input,
    required SyncMode mode,
    required Directory outDir,
  }) {
    final run = _Run();
    final result = _sync(run, video, input, mode, outDir);
    return SyncJob._(result, run.cancel);
  }

  Future<Result<SyncOutcome, LumeError>> _sync(
    _Run run,
    String video,
    SyncInput input,
    SyncMode mode,
    Directory outDir,
  ) async {
    final alass = _tools.locate(BundledTool.alass);
    if (alass == null) return _missing('alass-cli');
    final ffmpeg = _tools.locate(BundledTool.ffmpeg);
    if (ffmpeg == null) return _missing('ffmpeg');
    if (_tools.locate(BundledTool.ffprobe) == null) return _missing('ffprobe');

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

      final failure = await _runTool(
        run,
        alass.path,
        [
          video,
          source,
          written.path,
          if (mode == SyncMode.quick) '--no-splits',
        ],
        environment: _tools.alassEnvironment(),
        deadline: deadline,
      );
      if (failure != null) return Result.failure(failure);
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

  /// Runs one tool to the end; null when it exited 0.
  Future<LumeError?> _runTool(
    _Run run,
    String executable,
    List<String> args, {
    required DateTime deadline,
    Map<String, String>? environment,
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
      process.stdout.drain<void>(),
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
    await drained.timeout(const Duration(seconds: 2), onTimeout: () => []);

    if (run.cancelled) return _cancelled;
    if (timedOut) {
      return LumeError(
        code: LumeErrorCode.syncFailed,
        message: 'Sync took longer than ${_timeout.inSeconds} seconds.',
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

/// Sync service for the running app.
@Riverpod(keepAlive: true)
SyncService syncService(Ref ref) =>
    SyncService(tools: ref.watch(toolLocatorProvider));

/// Where synced files of a video go: `<appSupport>/subtitles/<mediaKey>/`
/// (docs/02 — Persistence locations).
Future<Directory> syncedSubtitlesDir(String mediaKey) async =>
    Directory(p.join((await appSubtitlesDir()).path, mediaKey));
