import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/daos/library_dao.dart';
import 'package:lume/data/db/database.dart';

import 'support/music_seed.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase.forTesting();
    await seedLibrary(db);
  });

  tearDown(() => db.close());

  Future<LibrarySearch> search(String query) => db.libraryDao.search(query);
  List<String> songs(LibrarySearch r) => [for (final t in r.songs) t.title];

  test('a blank query finds nothing', () async {
    expect((await search('')).isEmpty, isTrue);
    expect((await search('   ')).isEmpty, isTrue);
  });

  test('matches song titles, ignoring case', () async {
    final result = await search('AMBER');

    expect(songs(result), ['Amber']);
    expect(result.albums, isEmpty);
    expect(result.artists, isEmpty);
  });

  test('an artist name finds the artist, their albums and songs', () async {
    final result = await search('ada');

    expect(result.artists.map((a) => a.name), ['Ada North']);
    expect(result.albums.map((a) => a.title), ['Night Lines', 'Second Light']);
    expect(songs(result), ['Amber', 'Blue Hour', 'Coastline']);
  });

  test('an album title finds the album and its songs', () async {
    final result = await search('tides');

    expect(result.albums.single.title, 'Tides');
    expect(result.albums.single.trackCount, 2);
    expect(songs(result), ['Driftwood', 'echo']);
  });

  test('every word must match, in any field', () async {
    expect(songs(await search('bo drift')), ['Driftwood']);
    expect(songs(await search('ada lines')), ['Amber', 'Blue Hour']);
    expect((await search('ada drift')).isEmpty, isTrue);
  });

  test('matches inside words', () async {
    expect(songs(await search('ift')), ['Driftwood']);
  });

  test('names starting with the query come first', () async {
    // Every song has an "e" somewhere; only "echo" starts with one.
    expect(songs(await search('e')), [
      'echo',
      'Amber',
      'Blue Hour',
      'Coastline',
      'Driftwood',
    ]);
  });

  test('% and _ are matched as plain characters', () async {
    expect((await search('%')).isEmpty, isTrue);
    expect((await search('_')).isEmpty, isTrue);
    expect((await search(r'\')).isEmpty, isTrue);
  });

  test('limits each group', () async {
    final result = await db.libraryDao.search('a', songLimit: 2, groupLimit: 1);

    expect(result.songs, hasLength(2));
    expect(result.albums, hasLength(1));
    expect(result.artists, hasLength(1));
  });

  test('searchTerms splits on spaces and escapes LIKE characters', () {
    expect(searchTerms('  blue   hour '), ['blue', 'hour']);
    expect(searchTerms('100%_off'), [r'100\%\_off']);
    expect(searchTerms('a b c d e f g h'), hasLength(6));
  });
}
