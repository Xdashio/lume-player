import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:lume/data/db/daos/library_dao.dart';
import 'package:lume/data/db/daos/lyrics_dao.dart';
import 'package:lume/data/db/daos/media_dao.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/data/db/daos/settings_dao.dart';
import 'package:lume/data/db/daos/video_dao.dart';
import 'package:lume/data/db/tables.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

/// Main SQLite database for Lume (docs/03-DATA-MODEL.md).
@DriftDatabase(
  tables: [
    MediaFiles,
    MediaPrefs,
    ExternalSubtitles,
    LibraryFolders,
    VideoFolders,
    VideoItems,
    Albums,
    Artists,
    Tracks,
    Playlists,
    PlaylistItems,
    QueueState,
    Lyrics,
    Settings,
  ],
  daos: [MediaDao, LibraryDao, PlaylistDao, LyricsDao, SettingsDao, VideoDao],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens a file-backed database (used by production and persistence tests).
  AppDatabase.forFile(File file)
    : super(NativeDatabase.createInBackground(file));

  /// Opens an isolated in-memory database for unit tests.
  AppDatabase.forTesting() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // 2: a video can be taken off Continue watching (V-05).
      if (from < 2) await m.addColumn(mediaFiles, mediaFiles.continueHidden);
      // 3: video folders and the videos found in them (V-06).
      if (from < 3) {
        await m.createTable(videoFolders);
        await m.createTable(videoItems);
      }
      // 4: when the saved queue last played (UX-15).
      if (from < 4) await m.addColumn(queueState, queueState.playedAt);
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Opens `<appSupport>/lume.db` using `path_provider`.
  static Future<AppDatabase> openDefault() async {
    final supportDir = await getApplicationSupportDirectory();
    await supportDir.create(recursive: true);
    final dbFile = File(p.join(supportDir.path, 'lume.db'));
    return AppDatabase.forFile(dbFile);
  }
}
