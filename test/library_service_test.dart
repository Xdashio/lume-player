import 'dart:io';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lume/data/db/database.dart';
import 'package:lume/services/cover_art.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:lume/services/library_service.dart';
import 'package:path/path.dart' as p;

/// A one-second MP3 (made with ffmpeg) that tests copy and tag.
final _tone = File('test/fixtures/tone.mp3');

void main() {
  late AppDatabase db;
  late LibraryService library;
  late Directory dir;
  late Directory music;
  var clock = DateTime(2026);

  setUp(() {
    db = AppDatabase.forTesting();
    library = LibraryService(db);
    dir = Directory.systemTemp.createTempSync('lume_library_');
    music = Directory(p.join(dir.path, 'Music'))..createSync();
  });

  tearDown(() async {
    await library.dispose();
    await db.close();
    dir.deleteSync(recursive: true);
  });

  /// Copies the tone to [name] under [music] with these tags, and a new
  /// modified time so the scanner sees a change.
  String song(
    String name, {
    String? title,
    String? artist,
    String? albumArtist,
    String? album,
    int? track,
    int? year,
    Directory? into,
  }) {
    // [name] uses `/`; the scanner stores native paths.
    final file = File(
      p.joinAll([(into ?? music).path, ...p.posix.split(name)]),
    );
    file.parent.createSync(recursive: true);
    _tone.copySync(file.path);
    updateMetadata(file, (meta) {
      final m = meta as Mp3Metadata
        ..songName = title
        ..leadPerformer = artist
        ..bandOrOrchestra = albumArtist
        ..album = album
        ..trackNumber = track
        ..year = year
        // The tag writer stores TLEN in ms, which the reader takes as
        // seconds for short files, so leave it out.
        ..duration = null;
      if (title == null && artist == null && album == null) {
        m.songName = null;
      }
    });
    clock = clock.add(const Duration(minutes: 1));
    file.setLastModifiedSync(clock);
    return file.path;
  }

  Future<Track> trackAt(String path) =>
      (db.select(db.tracks)..where((t) => t.path.equals(path))).getSingle();

  Future<List<(String, String)>> albums() async => [
    for (final a in await db.libraryDao.listAlbums()) (a.title, a.albumArtist),
  ]..sort((a, b) => '$a'.compareTo('$b'));

  Future<ScanSummary> add() async {
    await library.addFolder(music.path);
    return library.scanAll();
  }

  test('a scan reads tags and groups albums by album artist', () async {
    final one = song(
      'Dawn/01 Rise.mp3',
      title: 'Rise',
      artist: 'Ama',
      album: 'Dawn',
      track: 1,
      year: 2021,
    );
    song('Dawn/02 Set.mp3', title: 'Set', artist: 'Ama', album: 'Dawn');
    // A compilation: different artists, one album artist.
    song(
      'Mix/a.mp3',
      title: 'A',
      artist: 'Kofi',
      albumArtist: 'Various Artists',
      album: 'Summer Mix',
    );
    song(
      'Mix/b.mp3',
      title: 'B',
      artist: 'Lina',
      albumArtist: 'Various Artists',
      album: 'Summer Mix',
    );
    // Same title, other artist: another album.
    song('Other/dawn.mp3', title: 'Dawn', artist: 'Zed', album: 'Dawn');

    final summary = await add();
    expect(summary.files, 5);
    expect(summary.updated, 5);
    expect(await albums(), [
      ('Dawn', 'Ama'),
      ('Dawn', 'Zed'),
      ('Summer Mix', 'Various Artists'),
    ]);
    final artists = await db.libraryDao.listArtists();
    expect(artists.map((a) => a.name).toSet(), {'Ama', 'Kofi', 'Lina', 'Zed'});

    final rise = await trackAt(one);
    expect(rise.title, 'Rise');
    expect(rise.albumArtist, 'Ama', reason: 'falls back to the artist');
    expect(rise.trackNo, 1);
    expect(rise.year, 2021);
    expect(rise.codec, 'MP3');
    expect(rise.durationMs, greaterThan(0));
    final dawn = (await db.libraryDao.listAlbums()).firstWhere(
      (a) => a.albumArtist == 'Ama',
    );
    expect(rise.albumId, dawn.id);
    expect(dawn.year, 2021);
    final folder = (await library.folders()).single;
    expect(folder.lastScanAt, isNotNull);
  });

  test('files without tags are named after the file', () async {
    final path = song('loose/Voice memo.mp3');
    File(p.join(music.path, 'cover.jpg')).writeAsStringSync('not music');
    File(p.join(music.path, 'notes.txt')).writeAsStringSync('nope');

    final summary = await add();
    expect(summary.files, 1);
    final track = await trackAt(path);
    expect(track.title, 'Voice memo');
    expect(track.artist, unknownArtist);
    expect(track.album, unknownAlbum);
  });

  test(
    'a rescan reads only files that changed and keeps play counts',
    () async {
      final a = song('a.mp3', title: 'A', artist: 'Ama', album: 'One');
      song('b.mp3', title: 'B', artist: 'Ama', album: 'One');
      await add();
      final id = (await trackAt(a)).id;
      await (db.update(db.tracks)..where((t) => t.id.equals(id))).write(
        const TracksCompanion(playCount: Value(5)),
      );

      final same = await library.scanAll();
      expect(same.files, 2);
      expect(same.updated, 0);

      // Retagged into another album.
      song('a.mp3', title: 'A2', artist: 'Ama', album: 'Two');
      final changed = await library.scanAll();
      expect(changed.updated, 1);
      final track = await trackAt(a);
      expect(track.id, id, reason: 'same row, updated in place');
      expect(track.title, 'A2');
      expect(track.album, 'Two');
      expect(track.playCount, 5);
      expect(await albums(), [('One', 'Ama'), ('Two', 'Ama')]);
    },
  );

  test('files that are gone leave the library with their albums', () async {
    final a = song('a.mp3', title: 'A', artist: 'Ama', album: 'One');
    song('b.mp3', title: 'B', artist: 'Bo', album: 'Two');
    await add();

    File(a).deleteSync();
    final summary = await library.scanAll();
    expect(summary.removed, 1);
    expect((await db.libraryDao.listTracks()).map((t) => t.title), ['B']);
    expect(await albums(), [('Two', 'Bo')]);
    expect((await db.libraryDao.listArtists()).map((a) => a.name), ['Bo']);
  });

  test('a folder that is missing keeps its tracks', () async {
    song('a.mp3', title: 'A', artist: 'Ama', album: 'One');
    await add();

    music.renameSync(p.join(dir.path, 'Unplugged'));
    final summary = await library.scanAll();
    expect(summary.removed, 0);
    expect(await db.libraryDao.listTracks(), hasLength(1));
  });

  test('removing a folder removes its tracks, albums and artists', () async {
    song('a.mp3', title: 'A', artist: 'Ama', album: 'One');
    final other = Directory(p.join(dir.path, 'Other'))..createSync();
    song('b.mp3', title: 'B', artist: 'Bo', album: 'Two', into: other);
    final folder = await library.addFolder(music.path);
    await library.addFolder(other.path);
    await library.scanAll();
    expect(await db.libraryDao.listTracks(), hasLength(2));

    await library.removeFolder(folder.id);
    expect((await db.libraryDao.listTracks()).map((t) => t.title), ['B']);
    expect(await albums(), [('Two', 'Bo')]);
    expect((await db.libraryDao.listArtists()).map((a) => a.name), ['Bo']);
  });

  test('progress counts up to the total and ends idle', () async {
    for (var i = 0; i < 30; i++) {
      song('s$i.mp3', title: 'S$i', artist: 'Ama', album: 'Big');
    }
    final seen = <ScanProgress>[];
    final sub = library.progress.listen(seen.add);
    await add();
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(seen.first.running, isTrue);
    expect(seen.where((s) => s.running && s.total == 30), isNotEmpty);
    expect(
      seen.where((s) => s.running && s.scanned > 0 && s.scanned < 30),
      isNotEmpty,
      reason: 'updates while it runs',
    );
    expect(seen.last, const ScanProgress(scanned: 30, total: 30));
    expect(library.current.running, isFalse);
  });

  test('a scan asked for while one runs scans again after it', () async {
    song('a.mp3', title: 'A', artist: 'Ama', album: 'One');
    await library.addFolder(music.path);
    final first = library.scanAll();
    song('b.mp3', title: 'B', artist: 'Ama', album: 'One');
    final second = library.scanAll();
    expect(identical(await first, await second), isTrue);
    expect(await db.libraryDao.listTracks(), hasLength(2));
  });

  test('adding a folder that does not exist fails', () async {
    expect(
      () => library.addFolder(p.join(dir.path, 'nope')),
      throwsA(isA<FileSystemException>()),
    );
  });

  group('covers', () {
    late LibraryService covered;
    late List<List<String>> asked;
    late String artDir;

    setUp(() {
      asked = [];
      artDir = p.join(dir.path, 'art');
      covered = LibraryService(
        db,
        findCover: (paths) async {
          asked.add(paths);
          return findCover(paths, artDir);
        },
      );
    });

    tearDown(() => covered.dispose());

    void coverIn(String folder) =>
        File(p.join(music.path, folder, 'cover.jpg'))
            .writeAsBytesSync(img.encodeJpg(img.Image(width: 32, height: 32)));

    Future<String?> albumArt(String title) async =>
        (await db.libraryDao.listAlbums())
            .firstWhere((a) => a.title == title)
            .artHash;

    test('an album gets its cover once and its tracks share it', () async {
      song('Dawn/01.mp3', title: 'Rise', artist: 'Ama', album: 'Dawn');
      song('Dawn/02.mp3', title: 'Set', artist: 'Ama', album: 'Dawn');
      song('Bare/01.mp3', title: 'Plain', artist: 'Ama', album: 'Bare');
      coverIn('Dawn');
      await db.libraryDao.addFolder(music.path);

      await covered.scanAll();

      final hash = await albumArt('Dawn');
      expect(hash, isNotNull);
      expect(coverFile(artDir, hash!).existsSync(), isTrue);
      expect(await albumArt('Bare'), isNull);
      final tracks = await db.libraryDao.listTracks();
      expect(
        {for (final t in tracks) t.title: t.artHash},
        {'Rise': hash, 'Set': hash, 'Plain': null},
      );
      expect(asked, hasLength(2), reason: 'one look per album');

      // A new track joins an album that has a cover: no new look.
      asked.clear();
      final late = song(
        'Dawn/03.mp3',
        title: 'Noon',
        artist: 'Ama',
        album: 'Dawn',
      );
      await covered.scanAll();
      expect((await trackAt(late)).artHash, hash);
      expect(asked, isEmpty);
    });

    test(
      'an album without a cover is looked at again when it changes',
      () async {
        final one = song(
          'Bare/01.mp3',
          title: 'Plain',
          artist: 'Ama',
          album: 'Bare',
        );
        await db.libraryDao.addFolder(music.path);
        await covered.scanAll();
        expect(await albumArt('Bare'), isNull);

        // Nothing changed: the album isn't looked at again.
        asked.clear();
        await covered.scanAll();
        expect(asked, isEmpty);

        coverIn('Bare');
        File(one).setLastModifiedSync(DateTime(2030));
        await covered.scanAll();
        expect(await albumArt('Bare'), isNotNull);
      },
    );

    test('a cover that fails is skipped and the scan finishes', () async {
      song('Dawn/01.mp3', title: 'Rise', artist: 'Ama', album: 'Dawn');
      await db.libraryDao.addFolder(music.path);
      final failing = LibraryService(
        db,
        findCover: (_) async => throw const FileSystemException('boom'),
      );
      addTearDown(failing.dispose);

      final summary = await failing.scanAll();

      expect(summary.updated, 1);
      expect(await albumArt('Dawn'), isNull);
    });
  });
}
