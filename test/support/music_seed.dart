import 'package:drift/drift.dart' show Value;
import 'package:lume/data/db/database.dart';

/// Puts a small music library straight into [db]: one folder, two
/// artists, three albums and five songs.
Future<int> seedLibrary(AppDatabase db, {String folder = '/music'}) async {
  final dao = db.libraryDao;
  final folderId = await dao.addFolder(folder);
  Future<void> song(
    String title,
    String artist,
    String album, {
    int trackNo = 1,
    int durationMs = 180000,
    int? year,
    String? albumArtist,
  }) async {
    final artistId = await dao.artistId(artist);
    final albumId = await dao.albumId(album, albumArtist ?? artist, year);
    await dao.upsertTrack(
      TracksCompanion.insert(
        path: '$folder/$artist/$album/$trackNo $title.mp3',
        folderId: folderId,
        mtime: 1,
        title: title,
        artist: artist,
        albumArtist: albumArtist ?? artist,
        album: album,
        albumId: albumId,
        artistId: artistId,
        durationMs: durationMs,
        trackNo: Value(trackNo),
        year: Value(year),
      ),
    );
  }

  await song('Blue Hour', 'Ada North', 'Night Lines', year: 2021);
  await song(
    'Amber',
    'Ada North',
    'Night Lines',
    trackNo: 2,
    durationMs: 95000,
    year: 2021,
  );
  await song('Coastline', 'Ada North', 'Second Light', durationMs: 240000);
  await song('Driftwood', 'Bo Lake', 'Tides', durationMs: 200000);
  await song('echo', 'Bo Lake', 'Tides', trackNo: 2, durationMs: 60000);
  return folderId;
}
