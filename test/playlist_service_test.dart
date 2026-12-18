import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/playlists/data/playlist_service.dart';
import 'package:path/path.dart' as p;

import 'support/music_seed.dart';

void main() {
  late AppDatabase db;
  late PlaylistService service;
  late Directory dir;
  late Map<String, Track> songs;
  var clock = DateTime(2026, 12, 13, 9);

  setUp(() async {
    db = AppDatabase.forTesting();
    clock = DateTime(2026, 12, 13, 9);
    service = PlaylistService(db, now: () => clock);
    dir = Directory.systemTemp.createTempSync('lume_playlists_');
    await seedLibrary(db, folder: dir.path);
    songs = {for (final t in await db.libraryDao.listTracks()) t.title: t};
  });

  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Future<int> make(String name, [List<String> titles = const []]) async {
    final id = (await service.create(name)).valueOrNull!;
    await service.addTracks(id, [for (final t in titles) songs[t]!.id]);
    return id;
  }

  Future<List<String>> titlesOf(int id) async => [
    for (final item in await db.playlistDao.playlistTracks(id))
      item.track.title,
  ];

  test('lists the first different covers in playlist order (UX-09)', () async {
    for (final (title, hash) in [
      ('echo', 'e1'),
      ('Amber', 'n1'),
      ('Blue Hour', 'n1'),
      ('Coastline', 's1'),
    ]) {
      await db.customStatement(
        'UPDATE tracks SET art_hash = ? WHERE title = ?',
        [hash, title],
      );
    }
    await make('Mix', ['echo', 'Amber', 'Driftwood', 'Blue Hour', 'Coastline']);
    final list = await db.playlistDao.watchPlaylists().first;
    expect(list.single.artHashes, ['e1', 'n1', 's1']);
  });

  group('create, rename, delete', () {
    test('makes a playlist with a trimmed name', () async {
      final id = await make('  Road trip ');
      final playlist = await db.playlistDao.playlistById(id);
      expect(playlist!.name, 'Road trip');
    });

    test('refuses a blank name', () async {
      final made = await service.create('   ');
      expect(made.errorOrNull?.code, LumeErrorCode.invalidSetting);
      expect(await db.playlistDao.listPlaylists(), isEmpty);

      final id = await make('Mix');
      final renamed = await service.rename(id, '');
      expect(renamed.isFailure, isTrue);
      expect((await db.playlistDao.playlistById(id))!.name, 'Mix');
    });

    test('renames and stamps the playlist', () async {
      final id = await make('Mix');
      clock = clock.add(const Duration(hours: 1));
      await service.rename(id, 'Evening');
      final playlist = await db.playlistDao.playlistById(id);
      expect(playlist!.name, 'Evening');
      expect(playlist.updatedAt, clock);
    });

    test('deleting a playlist keeps its songs in the library', () async {
      final id = await make('Mix', ['Amber', 'echo']);
      expect((await service.delete(id)).isSuccess, isTrue);
      expect(await db.playlistDao.playlistById(id), isNull);
      expect(await db.playlistDao.playlistTracks(id), isEmpty);
      expect(await db.libraryDao.listTracks(), hasLength(5));
    });
  });

  group('songs', () {
    test('adds songs at the end, the same song twice if asked', () async {
      final id = await make('Mix', ['Amber', 'echo']);
      final added = await service.addTracks(id, [
        songs['Amber']!.id,
        songs['Driftwood']!.id,
      ]);
      expect(added.valueOrNull, hasLength(2));
      expect(await titlesOf(id), ['Amber', 'echo', 'Amber', 'Driftwood']);
    });

    test('removes one row and closes the gap', () async {
      final id = await make('Mix', ['Amber', 'echo', 'Amber', 'Coastline']);
      final items = await db.playlistDao.playlistTracks(id);
      await service.removeTrack(id, items[2].itemId);
      expect(await titlesOf(id), ['Amber', 'echo', 'Coastline']);

      final positions = [
        for (final row in await db.select(db.playlistItems).get()) row.position,
      ]..sort();
      expect(positions, [0, 1, 2]);
    });

    test('Undo of an add takes out just the rows it added', () async {
      final id = await make('Mix', ['Amber']);
      final added = await service.addTracks(id, [
        songs['echo']!.id,
        songs['Amber']!.id,
      ]);
      await service.removeItems(id, added.valueOrNull!);
      expect(await titlesOf(id), ['Amber']);
    });

    test('Undo of a removal puts songs back where they were', () async {
      final id = await make('Mix', ['Amber', 'echo', 'Coastline', 'Driftwood']);
      final items = await db.playlistDao.playlistTracks(id);
      await service.removeTrack(id, items[1].itemId);
      await service.removeTrack(id, items[3].itemId);
      await service.restoreItems(id, [
        (1, songs['echo']!.id),
        (3, songs['Driftwood']!.id),
      ]);
      expect(await titlesOf(id), ['Amber', 'echo', 'Coastline', 'Driftwood']);
      final positions = [
        for (final row in await db.select(db.playlistItems).get()) row.position,
      ]..sort();
      expect(positions, [0, 1, 2, 3]);
    });

    test('reorders by row ids and ignores ids of other playlists', () async {
      final id = await make('Mix', ['Amber', 'echo', 'Coastline']);
      final other = await make('Other', ['Driftwood']);
      final items = await db.playlistDao.playlistTracks(id);
      final stranger = (await db.playlistDao.playlistTracks(other)).single;

      await service.reorder(id, [
        items[2].itemId,
        stranger.itemId,
        items[0].itemId,
      ]);

      // The row left out keeps its place after the ones given.
      expect(await titlesOf(id), ['Coastline', 'Amber', 'echo']);
      expect(await titlesOf(other), ['Driftwood']);
    });

    test('the list shows each playlist with its count and length', () async {
      await make('b list', ['Amber', 'echo']);
      await make('A list');
      final list = await db.playlistDao.watchPlaylists().first;
      expect([for (final s in list) s.name], ['A list', 'b list']);
      expect(list[0].trackCount, 0);
      expect(list[1].trackCount, 2);
      expect(list[1].durationMs, 95000 + 60000);
    });

    test('a song that leaves the library leaves its playlists', () async {
      final id = await make('Mix', ['Amber', 'echo']);
      await db.libraryDao.deleteTracksAt([songs['Amber']!.path]);
      expect(await titlesOf(id), ['echo']);
    });
  });

  group('.m3u', () {
    String song(String title) => songs[title]!.path;

    test('import resolves relative and Windows-style entries and counts '
        'the songs it skips', () async {
      final lists = Directory(p.join(dir.path, 'lists'))..createSync();
      final file = File(p.join(lists.path, 'Road trip.m3u'))
        ..writeAsStringSync(
          '#EXTM3U\r\n'
          '#EXTINF:95,Amber\r\n'
          '${p.relative(song('Amber'), from: lists.path)}\r\n'
          '${p.relative(song('echo'), from: lists.path).replaceAll('/', r'\')}'
          '\r\n'
          '${song('Driftwood')}\r\n'
          'not/in/the/library.mp3\r\n',
        );

      final imported = (await service.importM3u(file.path)).valueOrNull!;

      expect(imported.name, 'Road trip');
      expect(imported.added, 3);
      expect(imported.missing, 1);
      expect(await titlesOf(imported.playlistId), [
        'Amber',
        'echo',
        'Driftwood',
      ]);
    });

    test('import reads file URIs and a Latin-1 file', () async {
      final file = File(p.join(dir.path, 'Café.m3u'))
        ..writeAsBytesSync(
          latin1.encode(
            '#EXTINF:95,Caf\u00e9 mix\n'
            '${Uri.file(song('Amber'))}\n'
            '${song('echo')}\n',
          ),
        );

      final imported = (await service.importM3u(file.path)).valueOrNull!;

      expect(imported.name, 'Café');
      expect(imported.added, 2);
      expect(imported.missing, 0);
      expect(await titlesOf(imported.playlistId), ['Amber', 'echo']);
    });

    test(
      'on Windows, import matches paths in any letter case and slash',
      () async {
        final windows = PlaylistService(db, now: () => clock, windows: true);
        final any = (await db.libraryDao.listTracks()).first;
        await db
            .into(db.tracks)
            .insert(
              any
                  .toCompanion(true)
                  .copyWith(
                    id: const Value.absent(),
                    path: const Value(r'C:\Music\Song.mp3'),
                    title: const Value('Windows song'),
                  ),
            );
        final file = File(p.join(dir.path, 'win.m3u'))
          ..writeAsStringSync('c:/music/SONG.MP3\r\n');

        final imported = (await windows.importM3u(file.path)).valueOrNull!;

        expect(imported.added, 1);
        expect(await titlesOf(imported.playlistId), ['Windows song']);
      },
    );

    test('import of a missing file fails without making a playlist', () async {
      final result = await service.importM3u(p.join(dir.path, 'nope.m3u'));
      expect(result.errorOrNull?.code, LumeErrorCode.fileNotFound);
      expect(await db.playlistDao.listPlaylists(), isEmpty);
    });

    test('export writes paths relative to where the file is saved, and '
        'imports back the same', () async {
      final id = await make('Mix', ['Coastline', 'Amber']);
      final out = p.join(dir.path, 'lists', 'Mix.m3u');
      Directory(p.dirname(out)).createSync();

      final written = await service.exportM3u(id, out);

      expect(written.valueOrNull, out);
      final lines = File(out).readAsLinesSync();
      expect(lines.first, '#EXTM3U');
      expect(lines[1], '#EXTINF:240,Coastline');
      expect(lines[2], p.relative(song('Coastline'), from: p.dirname(out)));
      expect(lines[2], startsWith('..'));

      final back = (await service.importM3u(out)).valueOrNull!;
      expect(back.missing, 0);
      expect(await titlesOf(back.playlistId), ['Coastline', 'Amber']);
    });

    test('export of a playlist that is gone fails', () async {
      final result = await service.exportM3u(99, p.join(dir.path, 'x.m3u'));
      expect(result.isFailure, isTrue);
    });
  });
}
