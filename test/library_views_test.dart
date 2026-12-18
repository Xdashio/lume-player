import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/services/settings_service.dart';
import 'package:riverpod/riverpod.dart';

import 'support/music_seed.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() async {
    db = AppDatabase.forTesting();
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    await seedLibrary(db);
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  Future<List<Track>> tracks() => db.libraryDao.watchTracks().first;
  List<String> titles(List<Track> list) => [for (final t in list) t.title];

  group('sortSongs', () {
    test('title ignores case', () async {
      final sorted = sortSongs(await tracks(), (
        by: SongSort.title,
        ascending: true,
      ));
      expect(titles(sorted), [
        'Amber',
        'Blue Hour',
        'Coastline',
        'Driftwood',
        'echo',
      ]);
    });

    test('artist falls back to album and track number', () async {
      final sorted = sortSongs(await tracks(), (
        by: SongSort.artist,
        ascending: true,
      ));
      expect(titles(sorted), [
        'Blue Hour',
        'Amber',
        'Coastline',
        'Driftwood',
        'echo',
      ]);
    });

    test('duration, longest first', () async {
      final sorted = sortSongs(await tracks(), (
        by: SongSort.duration,
        ascending: false,
      ));
      expect(titles(sorted).first, 'Coastline');
      expect(titles(sorted).last, 'echo');
    });

    test('date added, newest first', () async {
      final sorted = sortSongs(await tracks(), (
        by: SongSort.dateAdded,
        ascending: false,
      ));
      expect(titles(sorted).first, 'echo');
    });
  });

  test('picking the same field flips it; a new one starts fresh', () {
    final order = container.read(songOrderControllerProvider.notifier);
    expect(container.read(songOrderControllerProvider), (
      by: SongSort.title,
      ascending: true,
    ));

    order.sortBy(SongSort.title);
    expect(container.read(songOrderControllerProvider).ascending, isFalse);

    order.sortBy(SongSort.duration);
    expect(container.read(songOrderControllerProvider), (
      by: SongSort.duration,
      ascending: true,
    ));

    order.sortBy(SongSort.dateAdded);
    expect(container.read(songOrderControllerProvider).ascending, isFalse);
  });

  test('album summaries count songs and add up their length', () async {
    final albums = await db.libraryDao.watchAlbumSummaries().first;
    final night = albums.firstWhere((a) => a.title == 'Night Lines');

    expect(albums, hasLength(3));
    expect(night.albumArtist, 'Ada North');
    expect(night.year, 2021);
    expect(night.trackCount, 2);
    expect(night.durationMs, 275000);
  });

  test('albums sort by name, artist, year or recently added (UX-06)', () async {
    final albums = await db.libraryDao.watchAlbumSummaries().first;
    List<String> by(AlbumSort sort) => [
      for (final album in sortAlbums(albums, sort)) album.title,
    ];

    expect(by(AlbumSort.title), ['Night Lines', 'Second Light', 'Tides']);
    expect(by(AlbumSort.artist), ['Night Lines', 'Second Light', 'Tides']);
    expect(by(AlbumSort.year).first, 'Night Lines', reason: 'undated last');
    expect(by(AlbumSort.recentlyAdded), [
      'Tides',
      'Second Light',
      'Night Lines',
    ]);
  });

  test('artist summaries count songs and albums', () async {
    final artists = await db.libraryDao.watchArtistSummaries().first;
    final ada = artists.firstWhere((a) => a.name == 'Ada North');

    expect(artists.map((a) => a.name), ['Ada North', 'Bo Lake']);
    expect(ada.trackCount, 3);
    expect(ada.albumCount, 2);
    expect(ada.artHashes, isEmpty);
  });

  test("an artist's collage takes each album cover once (D-15)", () async {
    await db.customStatement(
      "UPDATE tracks SET art_hash = 'n' "
      "WHERE album = 'Night Lines'",
    );
    await db.customStatement(
      "UPDATE tracks SET art_hash = 'l' "
      "WHERE album = 'Second Light'",
    );
    final artists = await db.libraryDao.watchArtistSummaries().first;
    final ada = artists.firstWhere((a) => a.name == 'Ada North');
    expect(ada.artHashes, ['l', 'n']);
  });

  test('an album page lists its songs in track order', () async {
    final albums = await db.libraryDao.watchAlbumSummaries().first;
    final night = albums.firstWhere((a) => a.title == 'Night Lines');

    final songs = await db.libraryDao.watchAlbumTracks(night.id).first;
    expect(titles(songs), ['Blue Hour', 'Amber']);
    expect(await db.libraryDao.watchAlbum(-1).first, isNull);
  });

  test('an artist page lists their albums and songs', () async {
    final ada = (await db.libraryDao.watchArtistSummaries().first).first;

    final albums = await db.libraryDao.watchArtistAlbums(ada.id).first;
    final songs = await db.libraryDao.watchArtistTracks(ada.id).first;
    expect(
      albums.map((a) => a.title),
      unorderedEquals(['Night Lines', 'Second Light']),
    );
    expect(songs, hasLength(3));
  });

  test('the songs list follows the chosen order', () async {
    final sub = container.listen(librarySongsProvider, (_, _) {});
    addTearDown(sub.close);
    expect(
      titles(await container.read(librarySongsProvider.future)).first,
      'Amber',
    );

    container
        .read(songOrderControllerProvider.notifier)
        .sortBy(SongSort.duration);
    expect(
      titles(await container.read(librarySongsProvider.future)).first,
      'echo',
    );
  });
}
