import 'dart:io';

import 'package:drift/drift.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/file_hash.dart';
import 'package:lume/services/settings_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'media_history_service.g.dart';

/// A saved position resumes only past this point (docs/04 — Resume logic).
const resumeMinPosition = Duration(seconds: 30);

/// At or past this share of the duration a file counts as watched.
const completedRatio = 0.95;

/// How many videos Home lists under Recent.
const recentLimit = 24;

/// Turns a file path into its media key (docs/03 — Media key).
typedef MediaKeyHasher = Future<String> Function(String path);

/// The media key hasher; tests override it with a cheap one.
@Riverpod(keepAlive: true)
MediaKeyHasher mediaKeyHasher(Ref ref) => computeMediaKey;

/// Where video thumbnails are kept: `<appSupport>/thumbnails/`.
@Riverpod(keepAlive: true)
Future<Directory> thumbnailsDir(Ref ref) async {
  final support = await getApplicationSupportDirectory();
  return Directory(p.join(support.path, 'thumbnails'));
}

/// The history service over the app database.
@Riverpod(keepAlive: true)
MediaHistoryService mediaHistoryService(Ref ref) => MediaHistoryService(
  ref.watch(appDatabaseProvider),
  hasher: ref.watch(mediaKeyHasherProvider),
);

/// Where a file with [saved] position and [duration] should resume, or
/// null to start at the beginning (docs/04 — Resume logic): past 30s and
/// before 95%.
Duration? resumePoint(Duration saved, Duration duration) {
  if (duration <= Duration.zero) return null;
  if (saved <= resumeMinPosition) return null;
  if (saved.inMilliseconds >= duration.inMilliseconds * completedRatio) {
    return null;
  }
  return saved;
}

/// Whether [position] counts as having watched a file of [duration].
bool isCompleted(Duration position, Duration duration) =>
    duration > Duration.zero &&
    position.inMilliseconds >= duration.inMilliseconds * completedRatio;

/// Remembers every video Lume plays: its media key, the last position and
/// when it was played (`media_files`, docs/03).
class MediaHistoryService {
  /// Creates the service over [_db]; [hasher] makes media keys.
  MediaHistoryService(this._db, {this.hasher = computeMediaKey});

  final AppDatabase _db;

  /// Makes the media key for a path.
  final MediaKeyHasher hasher;

  /// Hashes the video at [path] and marks it played now.
  ///
  /// A known file keeps its saved position; a moved file gets its new path.
  Future<Result<MediaFile, LumeError>> register(String path) async {
    try {
      final file = File(path);
      if (!file.existsSync()) {
        return Result.failure(
          LumeError(code: LumeErrorCode.fileNotFound, message: path),
        );
      }
      final key = await hasher(path);
      await _db.mediaDao.upsertMediaFile(
        MediaFilesCompanion(
          mediaKey: Value(key),
          path: Value(path),
          size: Value(file.lengthSync()),
          kind: const Value('video'),
          title: Value(p.basenameWithoutExtension(path)),
          lastPlayedAt: Value(DateTime.now()),
          // Playing it again puts it back on Continue watching.
          continueHidden: const Value(false),
        ),
      );
      final row = await _db.mediaDao.getByKey(key);
      return Result.success(row!);
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  /// The saved per-file choices for [mediaKey] (`media_prefs`), or null.
  Future<Result<MediaPref?, LumeError>> prefs(String mediaKey) async {
    try {
      return Result.success(await _db.mediaDao.getPrefs(mediaKey));
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  /// Saves the audio track and audio delay chosen for [mediaKey]; other
  /// saved choices (subtitles, speed) stay as they are.
  Future<Result<void, LumeError>> saveAudioPrefs(
    String mediaKey, {
    required int? audioTrack,
    required int audioDelayMs,
  }) async {
    try {
      await _db.mediaDao.upsertPrefs(
        MediaPrefsCompanion(
          mediaKey: Value(mediaKey),
          audioTrack: Value(audioTrack),
          audioDelayMs: Value(audioDelayMs),
        ),
      );
      return const Result.success(null);
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  /// Saves the subtitle offset chosen for [mediaKey] (`sub_delay_ms`);
  /// other saved choices stay as they are.
  Future<Result<void, LumeError>> saveSubtitleDelay(
    String mediaKey, {
    required int subDelayMs,
  }) async {
    try {
      await _db.mediaDao.upsertPrefs(
        MediaPrefsCompanion(
          mediaKey: Value(mediaKey),
          subDelayMs: Value(subDelayMs),
        ),
      );
      return const Result.success(null);
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  /// Subtitle files the user loaded for [mediaKey], oldest first.
  Future<Result<List<String>, LumeError>> externalSubtitles(
    String mediaKey,
  ) async {
    try {
      final rows = await _db.mediaDao.listExternalSubtitles(mediaKey);
      return Result.success([for (final row in rows) row.path]);
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  /// Remembers that the subtitle file at [path] was loaded for [mediaKey]
  /// ([source]: `upload` for the picker and drops), once per file.
  Future<Result<void, LumeError>> addExternalSubtitle(
    String mediaKey,
    String path, {
    String source = 'upload',
    String? language,
    int? osFileId,
  }) async {
    try {
      await _db.mediaDao.addExternalSubtitle(
        mediaKey,
        path,
        source: source,
        language: language,
        osFileId: osFileId,
      );
      return const Result.success(null);
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  /// Saves the subtitle choice for [mediaKey]: a track id, `no` for off,
  /// or `file:` and a loaded file's path.
  Future<Result<void, LumeError>> saveSubtitlePrefs(
    String mediaKey, {
    required String subTrack,
  }) async {
    try {
      await _db.mediaDao.upsertPrefs(
        MediaPrefsCompanion(
          mediaKey: Value(mediaKey),
          subTrack: Value(subTrack),
        ),
      );
      return const Result.success(null);
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  /// Saves [position] for [mediaKey]; at 95% of [duration] it is watched.
  Future<Result<void, LumeError>> savePosition(
    String mediaKey,
    Duration position,
    Duration duration,
  ) async {
    try {
      await (_db.update(
        _db.mediaFiles,
      )..where((t) => t.mediaKey.equals(mediaKey))).write(
        MediaFilesCompanion(
          lastPositionMs: Value(position.inMilliseconds),
          durationMs: duration > Duration.zero
              ? Value(duration.inMilliseconds)
              : const Value.absent(),
          completed: Value(isCompleted(position, duration)),
        ),
      );
      return const Result.success(null);
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  /// Played videos, newest first, as they change.
  Stream<List<MediaFile>> watchRecent({int limit = recentLimit}) {
    final query = _db.select(_db.mediaFiles)
      ..where((t) => t.kind.equals('video') & t.lastPlayedAt.isNotNull())
      ..orderBy([(t) => OrderingTerm.desc(t.lastPlayedAt)])
      ..limit(limit);
    return query.watch();
  }

  /// Takes [mediaKey] off Recent. The row stays, so its position and
  /// track choices are still there if the file is opened again.
  Future<Result<void, LumeError>> removeFromRecent(String mediaKey) async {
    try {
      await (_db.update(_db.mediaFiles)
            ..where((t) => t.mediaKey.equals(mediaKey)))
          .write(const MediaFilesCompanion(lastPlayedAt: Value(null)));
      return const Result.success(null);
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  /// Marks [mediaKey] watched, or not watched, and starts it over either
  /// way: a watched video has nothing to resume, and an unwatched one
  /// starts from the beginning.
  ///
  /// A video from the library that was never played has no row yet; with
  /// its [path] one is added, kept off Recent (V-07).
  Future<Result<void, LumeError>> markWatched(
    String mediaKey, {
    required bool watched,
    String? path,
    int size = 0,
  }) async {
    final values = MediaFilesCompanion(
      completed: Value(watched),
      lastPositionMs: const Value(0),
    );
    try {
      final changed = await _update(mediaKey, values);
      if (changed == 0 && path != null) {
        await _db
            .into(_db.mediaFiles)
            .insert(
              values.copyWith(
                mediaKey: Value(mediaKey),
                path: Value(path),
                size: Value(size),
                kind: const Value('video'),
                title: Value(p.basenameWithoutExtension(path)),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
      return const Result.success(null);
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  /// Takes [mediaKey] off Continue watching and keeps where it stopped,
  /// so History still shows its progress. Playing it again puts it back.
  Future<Result<void, LumeError>> hideFromContinue(String mediaKey) =>
      _write(mediaKey, const MediaFilesCompanion(continueHidden: Value(true)));

  Future<Result<void, LumeError>> _write(
    String mediaKey,
    MediaFilesCompanion values,
  ) async {
    try {
      await _update(mediaKey, values);
      return const Result.success(null);
    } on Object catch (e) {
      return Result.failure(_dbError(e));
    }
  }

  Future<int> _update(String mediaKey, MediaFilesCompanion values) =>
      (_db.update(
        _db.mediaFiles,
      )..where((t) => t.mediaKey.equals(mediaKey))).write(values);

  LumeError _dbError(Object e) => LumeError(
    code: e is FileSystemException
        ? LumeErrorCode.fileNotFound
        : LumeErrorCode.database,
    message: e.toString(),
    cause: e,
  );
}
