import 'package:drift/drift.dart';

/// Every video or audio file Lume has played (docs/03-DATA-MODEL.md).
class MediaFiles extends Table {
  TextColumn get mediaKey => text()();
  TextColumn get path => text()();
  IntColumn get size => integer()();
  TextColumn get kind => text()();
  TextColumn get title => text().nullable()();
  IntColumn get durationMs => integer().nullable()();
  IntColumn get lastPositionMs => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastPlayedAt => dateTime().nullable()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();

  /// Taken off Continue watching by hand; the next play puts it back
  /// (schema 2, V-05).
  BoolColumn get continueHidden =>
      boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {mediaKey};
}

/// Per-file playback choices (docs/03-DATA-MODEL.md).
class MediaPrefs extends Table {
  TextColumn get mediaKey =>
      text().references(MediaFiles, #mediaKey, onDelete: KeyAction.cascade)();
  TextColumn get subTrack => text().nullable()();
  IntColumn get audioTrack => integer().nullable()();
  IntColumn get subDelayMs => integer().withDefault(const Constant(0))();
  IntColumn get audioDelayMs => integer().withDefault(const Constant(0))();
  RealColumn get speed => real().nullable()();

  @override
  Set<Column> get primaryKey => {mediaKey};
}

/// External subtitle files associated with a media file.
class ExternalSubtitles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mediaKey =>
      text().references(MediaFiles, #mediaKey, onDelete: KeyAction.cascade)();
  TextColumn get path => text()();
  TextColumn get language => text().nullable()();
  TextColumn get source => text()();
  IntColumn get osFileId => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Watched music library folders.
class LibraryFolders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastScanAt => dateTime().nullable()();
}

/// Watched video folders (schema 3, V-06).
class VideoFolders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastScanAt => dateTime().nullable()();
}

/// Every video found in the video folders (schema 3, V-06). What was
/// watched lives in [MediaFiles], joined by [mediaKey].
class VideoItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  IntColumn get folderId =>
      integer().references(VideoFolders, #id, onDelete: KeyAction.cascade)();
  TextColumn get mediaKey => text()();
  IntColumn get size => integer()();
  IntColumn get mtime => integer()();

  /// `movie`, `episode` or `other`, from the file name.
  TextColumn get kind => text()();

  /// The clean title: the film, or the show for an episode.
  TextColumn get title => text()();
  IntColumn get year => integer().nullable()();
  IntColumn get season => integer().nullable()();
  IntColumn get episode => integer().nullable()();

  /// When the scan first found it (Added lately).
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Music albums grouped by title + album artist.
class Albums extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  TextColumn get albumArtist => text()();
  IntColumn get year => integer().nullable()();
  TextColumn get artHash => text().nullable()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {title, albumArtist},
  ];
}

/// Music artists.
class Artists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  TextColumn get artHash => text().nullable()();
}

/// Music tracks in the library.
class Tracks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  IntColumn get folderId =>
      integer().references(LibraryFolders, #id, onDelete: KeyAction.cascade)();
  IntColumn get mtime => integer()();
  TextColumn get title => text()();
  TextColumn get artist => text()();
  TextColumn get albumArtist => text()();
  TextColumn get album => text()();
  IntColumn get albumId => integer().references(Albums, #id)();
  IntColumn get artistId => integer().references(Artists, #id)();
  IntColumn get trackNo => integer().nullable()();
  IntColumn get discNo => integer().nullable()();
  IntColumn get year => integer().nullable()();
  IntColumn get durationMs => integer()();
  TextColumn get genre => text().nullable()();
  TextColumn get codec => text().nullable()();
  IntColumn get sampleRate => integer().nullable()();
  IntColumn get bitrate => integer().nullable()();
  TextColumn get artHash => text().nullable()();
  BoolColumn get hasEmbeddedLyrics =>
      boolean().withDefault(const Constant(false))();
  RealColumn get replaygainTrack => real().nullable()();
  RealColumn get replaygainAlbum => real().nullable()();
  IntColumn get playCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastPlayedAt => dateTime().nullable()();
}

/// User music playlists.
class Playlists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
}

/// Ordered items inside a playlist.
class PlaylistItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get playlistId =>
      integer().references(Playlists, #id, onDelete: KeyAction.cascade)();
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
}

/// Singleton queue state restored on app launch.
class QueueState extends Table {
  IntColumn get id => integer().withDefault(const Constant(1))();
  TextColumn get trackIds => text().withDefault(const Constant('[]'))();
  IntColumn get currentIndex =>
      integer().named('index').withDefault(const Constant(0))();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  BoolColumn get shuffle => boolean().withDefault(const Constant(false))();
  TextColumn get repeat => text().withDefault(const Constant('off'))();

  /// When music last played, so a stale queue comes back hidden (UX-15).
  DateTimeColumn get playedAt => dateTime().nullable()();

  @override
  String get tableName => 'queue_state';

  @override
  Set<Column> get primaryKey => {id};
}

/// Cached lyrics per track.
class Lyrics extends Table {
  IntColumn get trackId =>
      integer().references(Tracks, #id, onDelete: KeyAction.cascade)();
  TextColumn get synced => text().nullable()();
  TextColumn get plain => text().nullable()();
  TextColumn get source => text()();
  DateTimeColumn get fetchedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {trackId};
}

/// JSON-encoded application settings key/value store.
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
