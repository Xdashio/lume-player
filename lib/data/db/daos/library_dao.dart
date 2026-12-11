import 'package:drift/drift.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/db/tables.dart';

part 'library_dao.g.dart';

/// Data access for watched folders, tracks, albums, and artists.
@DriftAccessor(tables: [LibraryFolders, Tracks, Albums, Artists])
class LibraryDao extends DatabaseAccessor<AppDatabase> with _$LibraryDaoMixin {
  LibraryDao(super.attachedDatabase);

  Future<List<LibraryFolder>> listFolders() => select(libraryFolders).get();

  Future<int> addFolder(String path) {
    return into(libraryFolders).insert(
      LibraryFoldersCompanion.insert(path: path),
      mode: InsertMode.insertOrIgnore,
    );
  }

  Future<int> deleteFolder(int id) {
    return (delete(libraryFolders)..where((t) => t.id.equals(id))).go();
  }

  Future<List<Track>> listTracks() => select(tracks).get();

  Future<List<Album>> listAlbums() => select(albums).get();

  Future<List<Artist>> listArtists() => select(artists).get();
}
