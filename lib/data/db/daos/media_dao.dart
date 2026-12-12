import 'package:drift/drift.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/db/tables.dart';

part 'media_dao.g.dart';

/// Data access for played media files, per-file preferences, and subtitles.
@DriftAccessor(tables: [MediaFiles, MediaPrefs, ExternalSubtitles])
class MediaDao extends DatabaseAccessor<AppDatabase> with _$MediaDaoMixin {
  MediaDao(super.attachedDatabase);

  Future<MediaFile?> getByKey(String mediaKey) {
    return (select(
      mediaFiles,
    )..where((t) => t.mediaKey.equals(mediaKey))).getSingleOrNull();
  }

  Future<void> upsertMediaFile(MediaFilesCompanion entry) {
    return into(mediaFiles).insertOnConflictUpdate(entry);
  }

  Future<MediaPref?> getPrefs(String mediaKey) {
    return (select(
      mediaPrefs,
    )..where((t) => t.mediaKey.equals(mediaKey))).getSingleOrNull();
  }

  Future<void> upsertPrefs(MediaPrefsCompanion entry) {
    return into(mediaPrefs).insertOnConflictUpdate(entry);
  }

  Future<List<ExternalSubtitle>> listExternalSubtitles(String mediaKey) {
    return (select(externalSubtitles)
          ..where((t) => t.mediaKey.equals(mediaKey))
          ..orderBy([(t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  /// Adds [path] for [mediaKey] unless that file is already listed.
  Future<void> addExternalSubtitle(
    String mediaKey,
    String path, {
    required String source,
    String? language,
    int? osFileId,
  }) => transaction(() async {
    final existing = await (select(
      externalSubtitles,
    )..where((t) => t.mediaKey.equals(mediaKey) & t.path.equals(path))).get();
    if (existing.isNotEmpty) return;
    await into(externalSubtitles).insert(
      ExternalSubtitlesCompanion.insert(
        mediaKey: mediaKey,
        path: path,
        source: source,
        language: Value(language),
        osFileId: Value(osFileId),
      ),
    );
  });
}
