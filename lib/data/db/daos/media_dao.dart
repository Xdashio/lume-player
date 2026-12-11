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
    return (select(
      externalSubtitles,
    )..where((t) => t.mediaKey.equals(mediaKey))).get();
  }
}
