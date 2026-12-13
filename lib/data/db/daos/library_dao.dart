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

  Future<LibraryFolder?> folderByPath(String path) => (select(
    libraryFolders,
  )..where((t) => t.path.equals(path))).getSingleOrNull();

  Future<void> markScanned(int folderId, DateTime at) =>
      (update(libraryFolders)..where((t) => t.id.equals(folderId))).write(
        LibraryFoldersCompanion(lastScanAt: Value(at)),
      );

  /// Stored mtime of every track in [folderIds], by path.
  Future<Map<String, int>> trackMtimes(Iterable<int> folderIds) async {
    final rows =
        await (selectOnly(tracks)
              ..addColumns([tracks.path, tracks.mtime])
              ..where(tracks.folderId.isIn(folderIds)))
            .get();
    return {
      for (final row in rows) row.read(tracks.path)!: row.read(tracks.mtime)!,
    };
  }

  /// Id of the artist called [name], added if new.
  Future<int> artistId(String name) async {
    await into(artists).insert(
      ArtistsCompanion.insert(name: name),
      mode: InsertMode.insertOrIgnore,
    );
    final row = await (select(
      artists,
    )..where((t) => t.name.equals(name))).getSingle();
    return row.id;
  }

  /// Id of the album [title] by [albumArtist], added if new. A year is
  /// filled in when the album has none yet.
  Future<int> albumId(String title, String albumArtist, int? year) async {
    await into(albums).insert(
      AlbumsCompanion.insert(
        title: title,
        albumArtist: albumArtist,
        year: Value(year),
      ),
      mode: InsertMode.insertOrIgnore,
    );
    final row =
        await (select(albums)..where(
              (t) => t.title.equals(title) & t.albumArtist.equals(albumArtist),
            ))
            .getSingle();
    if (row.year == null && year != null) {
      await (update(albums)..where((t) => t.id.equals(row.id))).write(
        AlbumsCompanion(year: Value(year)),
      );
    }
    return row.id;
  }

  /// Adds or updates the track at [entry]'s path. Play counts and other
  /// fields [entry] leaves absent are kept.
  Future<void> upsertTrack(TracksCompanion entry) => into(tracks)
      .insert(entry, onConflict: DoUpdate((_) => entry, target: [tracks.path]));

  Future<int> deleteTracksAt(Iterable<String> paths) =>
      (delete(tracks)..where((t) => t.path.isIn(paths))).go();

  /// Cover keys of albums [ids] (null where no cover is known yet).
  Future<Map<int, String?>> albumArt(Iterable<int> ids) async {
    final rows = await (select(albums)..where((a) => a.id.isIn(ids))).get();
    return {for (final a in rows) a.id: a.artHash};
  }

  /// Paths of album [albumId]'s tracks, in track order.
  Future<List<String>> albumTrackPaths(int albumId) async {
    final query = selectOnly(tracks)
      ..addColumns([tracks.path])
      ..where(tracks.albumId.equals(albumId))
      ..orderBy([
        OrderingTerm.asc(tracks.discNo),
        OrderingTerm.asc(tracks.trackNo),
        OrderingTerm.asc(tracks.path),
      ]);
    return [for (final row in await query.get()) row.read(tracks.path)!];
  }

  /// Sets album [albumId]'s cover key, and its tracks' that have none.
  Future<void> setAlbumArt(int albumId, String hash) async {
    await (update(albums)..where((a) => a.id.equals(albumId))).write(
      AlbumsCompanion(artHash: Value(hash)),
    );
    await (update(tracks)
          ..where((t) => t.albumId.equals(albumId) & t.artHash.isNull()))
        .write(TracksCompanion(artHash: Value(hash)));
  }

  /// Removes albums and artists no track points to any more.
  Future<void> deleteOrphans() async {
    await customStatement(
      'DELETE FROM albums WHERE id NOT IN (SELECT album_id FROM tracks)',
    );
    await customStatement(
      'DELETE FROM artists WHERE id NOT IN (SELECT artist_id FROM tracks)',
    );
  }

  Future<List<Track>> listTracks() => select(tracks).get();

  Future<List<Album>> listAlbums() => select(albums).get();

  Future<List<Artist>> listArtists() => select(artists).get();
}
