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

  /// Counts one play of track [id], played at [at] (P6-01).
  Future<void> markPlayed(int id, DateTime at) => customUpdate(
    'UPDATE tracks SET play_count = play_count + 1, last_played_at = ? '
    'WHERE id = ?',
    variables: [Variable.withDateTime(at), Variable.withInt(id)],
    updates: {tracks},
  );

  Future<List<Track>> listTracks() => select(tracks).get();

  /// The tracks whose path is one of [paths], by path. Long lists are
  /// looked up in chunks, so no query grows past SQLite's variable
  /// limit (used by the .m3u import, P6-04).
  Future<List<Track>> tracksAt(Iterable<String> paths) async {
    final wanted = paths.toSet().toList();
    final found = <Track>[];
    for (var start = 0; start < wanted.length; start += 500) {
      final end = start + 500 > wanted.length ? wanted.length : start + 500;
      final chunk = wanted.sublist(start, end);
      found.addAll(
        await (select(tracks)..where((t) => t.path.isIn(chunk))).get(),
      );
    }
    return found;
  }

  Future<List<Album>> listAlbums() => select(albums).get();

  Future<List<Artist>> listArtists() => select(artists).get();

  // Library views (P5-03). Streams re-emit as a scan writes, so the
  // views fill in while scanning.

  Stream<List<LibraryFolder>> watchFolders() => select(libraryFolders).watch();

  /// How many songs and albums the library holds (Settings → Library).
  Stream<({int songs, int albums})> watchCounts() =>
      customSelect(
        'SELECT (SELECT COUNT(*) FROM tracks) AS songs, '
        '(SELECT COUNT(*) FROM albums) AS albums',
        readsFrom: {tracks, albums},
      ).watchSingle().map(
        (row) =>
            (songs: row.read<int>('songs'), albums: row.read<int>('albums')),
      );

  /// Every track; callers sort.
  Stream<List<Track>> watchTracks() => select(tracks).watch();

  /// Albums with their track count and length, by title.
  Stream<List<AlbumSummary>> watchAlbumSummaries() => customSelect(
    '$_albumSummary GROUP BY a.id ORDER BY a.title COLLATE NOCASE, a.id',
    readsFrom: {albums, tracks},
  ).watch().map((rows) => rows.map(_albumRow).toList());

  /// Album [id] with its count and length, or null once it's gone.
  Stream<AlbumSummary?> watchAlbum(int id) => customSelect(
    '$_albumSummary WHERE a.id = ? GROUP BY a.id',
    variables: [Variable.withInt(id)],
    readsFrom: {albums, tracks},
  ).watch().map((rows) => rows.isEmpty ? null : _albumRow(rows.first));

  /// Album [id]'s tracks, in disc and track order.
  Stream<List<Track>> watchAlbumTracks(int id) =>
      (select(tracks)
            ..where((t) => t.albumId.equals(id))
            ..orderBy([
              (t) => OrderingTerm.asc(t.discNo),
              (t) => OrderingTerm.asc(t.trackNo),
              (t) => OrderingTerm.asc(t.title),
            ]))
          .watch();

  /// Artists that have tracks, with counts and a cover from one of their
  /// albums, by name.
  Stream<List<ArtistSummary>> watchArtistSummaries() => customSelect(
    '$_artistSummary GROUP BY ar.id ORDER BY ar.name COLLATE NOCASE',
    readsFrom: {artists, tracks},
  ).watch().map((rows) => rows.map(_artistRow).toList());

  /// Artist [id] with counts, or null once it's gone.
  Stream<ArtistSummary?> watchArtist(int id) => customSelect(
    '$_artistSummary WHERE ar.id = ? GROUP BY ar.id',
    variables: [Variable.withInt(id)],
    readsFrom: {artists, tracks},
  ).watch().map((rows) => rows.isEmpty ? null : _artistRow(rows.first));

  /// Artist [id]'s tracks, by album then track.
  Stream<List<Track>> watchArtistTracks(int id) =>
      (select(tracks)
            ..where((t) => t.artistId.equals(id))
            ..orderBy([
              (t) => OrderingTerm.asc(t.album),
              (t) => OrderingTerm.asc(t.discNo),
              (t) => OrderingTerm.asc(t.trackNo),
            ]))
          .watch();

  /// Albums artist [id] plays on, or that are filed under their name.
  Stream<List<AlbumSummary>> watchArtistAlbums(int id) => customSelect(
    '$_albumSummary WHERE a.id IN (SELECT album_id FROM tracks '
    'WHERE artist_id = ?1) OR a.album_artist = '
    '(SELECT name FROM artists WHERE id = ?1) '
    'GROUP BY a.id ORDER BY a.year, a.title COLLATE NOCASE',
    variables: [Variable.withInt(id)],
    readsFrom: {albums, tracks, artists},
  ).watch().map((rows) => rows.map(_albumRow).toList());

  /// Songs, albums and artists matching [query] (docs/07 — Search),
  /// case ignored. Every word of [query] must appear: in a song's title,
  /// artist or album; in an album's title or artist; in an artist's name.
  /// Names that start with the whole query come first, then A to Z.
  Future<LibrarySearch> search(
    String query, {
    int songLimit = 50,
    int groupLimit = 12,
  }) async {
    final terms = searchTerms(query);
    if (terms.isEmpty) return LibrarySearch.empty;
    final words = [for (final term in terms) Variable.withString('%$term%')];
    final prefix = Variable.withString('${terms.join(' ')}%');

    // Each word (?2, ?3, ...) must match one of [columns].
    String all(List<String> columns) => [
      for (var i = 0; i < terms.length; i++)
        '(${columns.map((c) => '$c LIKE ?${i + 2}$_escape').join(' OR ')})',
    ].join(' AND ');

    final songs = await customSelect(
      'SELECT * FROM tracks t '
      'WHERE ${all(['t.title', 't.artist', 't.album'])} '
      'ORDER BY t.title LIKE ?1$_escape DESC, '
      't.title COLLATE NOCASE, t.artist COLLATE NOCASE, t.id '
      'LIMIT $songLimit',
      variables: [prefix, ...words],
      readsFrom: {tracks},
    ).map((row) => tracks.map(row.data)).get();
    final albumRows = await customSelect(
      '$_albumSummary WHERE ${all(['a.title', 'a.album_artist'])} '
      'GROUP BY a.id ORDER BY a.title LIKE ?1$_escape DESC, '
      'a.title COLLATE NOCASE, a.id LIMIT $groupLimit',
      variables: [prefix, ...words],
      readsFrom: {albums, tracks},
    ).get();
    final artistRows = await customSelect(
      '$_artistSummary WHERE ${all(['ar.name'])} '
      'GROUP BY ar.id ORDER BY ar.name LIKE ?1$_escape DESC, '
      'ar.name COLLATE NOCASE LIMIT $groupLimit',
      variables: [prefix, ...words],
      readsFrom: {artists, tracks},
    ).get();
    return LibrarySearch(
      songs: songs,
      albums: albumRows.map(_albumRow).toList(),
      artists: artistRows.map(_artistRow).toList(),
    );
  }

  /// LIKE's escape character is a backslash ([searchTerms] uses it).
  static const _escape = r" ESCAPE '\'";

  static const _albumSummary =
      'SELECT a.id, a.title, a.album_artist, a.year, a.art_hash, '
      'COUNT(t.id) AS track_count, '
      'COALESCE(SUM(t.duration_ms), 0) AS duration_ms, '
      'MAX(t.id) AS newest_track '
      'FROM albums a JOIN tracks t ON t.album_id = a.id';

  static const _artistSummary =
      'SELECT ar.id, ar.name, COUNT(t.id) AS track_count, '
      'COUNT(DISTINCT t.album_id) AS album_count, '
      'MAX(t.art_hash) AS art_hash, '
      'GROUP_CONCAT(DISTINCT t.art_hash) AS art_hashes '
      'FROM artists ar JOIN tracks t ON t.artist_id = ar.id';

  AlbumSummary _albumRow(QueryRow row) => AlbumSummary(
    id: row.read<int>('id'),
    title: row.read<String>('title'),
    albumArtist: row.read<String>('album_artist'),
    year: row.readNullable<int>('year'),
    artHash: row.readNullable<String>('art_hash'),
    trackCount: row.read<int>('track_count'),
    durationMs: row.read<int>('duration_ms'),
    newestTrack: row.read<int>('newest_track'),
  );

  ArtistSummary _artistRow(QueryRow row) => ArtistSummary(
    id: row.read<int>('id'),
    name: row.read<String>('name'),
    trackCount: row.read<int>('track_count'),
    albumCount: row.read<int>('album_count'),
    artHash: row.readNullable<String>('art_hash'),
    artHashes: artistCovers(row.readNullable<String>('art_hashes')),
  );
}

/// An album as the library views show it.
class AlbumSummary {
  const AlbumSummary({
    required this.id,
    required this.title,
    required this.albumArtist,
    required this.year,
    required this.artHash,
    required this.trackCount,
    required this.durationMs,
    this.newestTrack = 0,
  });

  final int id;
  final String title;
  final String albumArtist;
  final int? year;
  final String? artHash;
  final int trackCount;
  final int durationMs;

  /// The id of its newest track: track ids grow as songs are added, so
  /// this orders albums by when they came in (Recently added, UX-06).
  final int newestTrack;
}

/// An artist as the library views show it.
class ArtistSummary {
  const ArtistSummary({
    required this.id,
    required this.name,
    required this.trackCount,
    required this.albumCount,
    required this.artHash,
    this.artHashes = const [],
  });

  final int id;
  final String name;
  final int trackCount;
  final int albumCount;
  final String? artHash;

  /// Up to four covers of their albums, for their collage (D-15), in a
  /// stable order.
  final List<String> artHashes;
}

/// Most covers in an artist's collage.
const artistCoverLimit = 4;

/// The covers in [joined] (SQLite's GROUP_CONCAT, comma separated) for
/// an artist's collage: sorted so it doesn't shuffle, first
/// [artistCoverLimit].
List<String> artistCovers(String? joined) {
  if (joined == null || joined.isEmpty) return const [];
  final hashes = joined.split(',').where((h) => h.isNotEmpty).toList()..sort();
  return hashes.take(artistCoverLimit).toList();
}

/// The words of a search box, ready for SQL LIKE: trimmed, split on
/// spaces, at most six, with LIKE's own characters escaped.
List<String> searchTerms(String query) => [
  for (final word in query.trim().split(RegExp(r'\s+')).take(6))
    if (word.isNotEmpty)
      word
          .replaceAll(r'\', r'\\')
          .replaceAll('%', r'\%')
          .replaceAll('_', r'\_'),
];

/// What a library search found, grouped (docs/07 — Search).
class LibrarySearch {
  const LibrarySearch({
    required this.songs,
    required this.albums,
    required this.artists,
  });

  static const empty = LibrarySearch(songs: [], albums: [], artists: []);

  final List<Track> songs;
  final List<AlbumSummary> albums;
  final List<ArtistSummary> artists;

  bool get isEmpty => songs.isEmpty && albums.isEmpty && artists.isEmpty;
}
