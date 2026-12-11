// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lyrics_dao.dart';

// ignore_for_file: type=lint
mixin _$LyricsDaoMixin on DatabaseAccessor<AppDatabase> {
  $LibraryFoldersTable get libraryFolders => attachedDatabase.libraryFolders;
  $AlbumsTable get albums => attachedDatabase.albums;
  $ArtistsTable get artists => attachedDatabase.artists;
  $TracksTable get tracks => attachedDatabase.tracks;
  $LyricsTable get lyrics => attachedDatabase.lyrics;
  LyricsDaoManager get managers => LyricsDaoManager(this);
}

class LyricsDaoManager {
  final _$LyricsDaoMixin _db;
  LyricsDaoManager(this._db);
  $$LibraryFoldersTableTableManager get libraryFolders =>
      $$LibraryFoldersTableTableManager(
        _db.attachedDatabase,
        _db.libraryFolders,
      );
  $$AlbumsTableTableManager get albums =>
      $$AlbumsTableTableManager(_db.attachedDatabase, _db.albums);
  $$ArtistsTableTableManager get artists =>
      $$ArtistsTableTableManager(_db.attachedDatabase, _db.artists);
  $$TracksTableTableManager get tracks =>
      $$TracksTableTableManager(_db.attachedDatabase, _db.tracks);
  $$LyricsTableTableManager get lyrics =>
      $$LyricsTableTableManager(_db.attachedDatabase, _db.lyrics);
}
