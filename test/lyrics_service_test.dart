import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/api/lrclib_client.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:lume/services/lyrics_service.dart';
import 'package:path/path.dart' as p;

import 'support/fake_lrclib.dart';
import 'support/music_seed.dart';

/// docs/05 · LRCLIB: embedded tag → sidecar .lrc → /get → /search, every
/// answer cached, "none" asked online again after 30 days.
void main() {
  late AppDatabase db;
  late Directory dir;
  late FakeLrclib server;
  late LyricsService service;
  late Map<String, String?> embedded;
  late DateTime clock;
  late Track song; // Blue Hour · Ada North · Night Lines · 3:00

  LyricsService build() => LyricsService(
    db,
    LrclibClient(dio: Dio()..httpClientAdapter = server),
    readEmbedded: (path) async => embedded[path],
    now: () => clock,
  );

  setUp(() async {
    db = AppDatabase.forTesting();
    dir = Directory.systemTemp.createTempSync('lume_lyrics_');
    await seedLibrary(db, folder: dir.path);
    song = (await db.libraryDao.listTracks()).firstWhere(
      (t) => t.title == 'Blue Hour',
    );
    server = FakeLrclib();
    embedded = {};
    clock = DateTime(2026, 12, 17, 9);
    service = build();
  });

  tearDown(() async {
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Future<Track> withEmbeddedFlag(Track t) async {
    await (db.update(db.tracks)..where((r) => r.id.equals(t.id))).write(
      const TracksCompanion(hasEmbeddedLyrics: Value(true)),
    );
    return (await db.libraryDao.listTracks()).firstWhere((r) => r.id == t.id);
  }

  File sidecar(String name, String text) {
    final file = File(p.join(p.dirname(song.path), name));
    file.parent.createSync(recursive: true);
    return file..writeAsStringSync(text);
  }

  Future<Lyric?> cached() => db.lyricsDao.getForTrack(song.id);

  group('local sources', () {
    test('an embedded LRC tag gives synced lines, offline', () async {
      final tagged = await withEmbeddedFlag(song);
      embedded[song.path] = '[00:01.00]One\n[00:02.50]Two';

      final result = await service.lyricsFor(tagged);

      expect(result.kind, LyricsKind.synced);
      expect(result.source, LyricsSource.embedded);
      expect(result.lines.map((l) => l.text), ['One', 'Two']);
      expect(server.requests, isEmpty);
      expect((await cached())!.source, 'embedded');
    });

    test('an embedded tag without stamps is plain', () async {
      final tagged = await withEmbeddedFlag(song);
      embedded[song.path] = 'Just the words\nno timings';
      final result = await service.lyricsFor(tagged);
      expect(result.kind, LyricsKind.plain);
      expect(result.plain, 'Just the words\nno timings');
    });

    test('a sidecar song.lrc is used when there is no tag', () async {
      sidecar('${p.basenameWithoutExtension(song.path)}.lrc', '[00:03.00]Lrc');
      final result = await service.lyricsFor(song);
      expect(result.kind, LyricsKind.synced);
      expect(result.source, LyricsSource.lrcFile);
      expect(result.lines.single.time, const Duration(seconds: 3));
      expect(server.requests, isEmpty);
    });

    test('a sidecar song.mp3.lrc works too', () async {
      sidecar('${p.basename(song.path)}.lrc', '[00:04.00]Double');
      final result = await service.lyricsFor(song);
      expect(result.lines.single.text, 'Double');
    });
  });

  group('LRCLIB', () {
    test('/get with the song details, then the cache', () async {
      server.replies.add(
        FakeReply(200, record(synced: '[00:01.00]Net', duration: 181)),
      );

      final first = await service.lyricsFor(song);
      final again = await service.lyricsFor(song);

      expect(first.kind, LyricsKind.synced);
      expect(first.source, LyricsSource.lrclib);
      expect(again.lines.single.text, 'Net');
      expect(server.requests.single.uri.queryParameters, {
        'track_name': 'Blue Hour',
        'artist_name': 'Ada North',
        'album_name': 'Night Lines',
        'duration': '180',
      });
    });

    test('/get 404 falls back to /search and picks the best match', () async {
      server.replies
        ..add(const FakeReply(404, {}))
        ..add(
          FakeReply(200, [
            record(
              track: 'Blue Hour',
              artist: 'Ada North',
              duration: 186,
              synced: '[00:01.00]Too long',
            ),
            record(
              id: 2,
              track: 'Blue Hour',
              artist: 'Someone Else',
              duration: 180,
              synced: '[00:01.00]Wrong artist',
            ),
            record(
              id: 3,
              track: 'Blue Hour',
              artist: 'Ada North',
              duration: 180,
              plain: 'Plain only',
            ),
            record(
              id: 4,
              track: 'Blue Hour (Remastered 2021)',
              artist: 'ada north',
              duration: 181.5,
              synced: '[00:01.00]Right',
            ),
          ]),
        );

      final result = await service.lyricsFor(song);

      expect(result.lines.single.text, 'Right');
      expect(server.requests.map((r) => r.uri.path), [
        '/api/get',
        '/api/search',
      ]);
    });

    test('a /get record whose length is off by more than 2 s is '
        'not used', () async {
      server.replies
        ..add(FakeReply(200, record(synced: '[00:01.00]Edit', duration: 183)))
        ..add(const FakeReply(200, []));
      final result = await service.lyricsFor(song);
      expect(result.kind, LyricsKind.none);
      expect(result.offline, isFalse);
    });

    test('an instrumental is cached and read back as one', () async {
      server.replies.add(FakeReply(200, record(instrumental: true)));
      expect((await service.lyricsFor(song)).kind, LyricsKind.instrumental);
      expect((await build().lyricsFor(song)).kind, LyricsKind.instrumental);
      expect(server.requests, hasLength(1));
    });

    test('no album: /get is skipped', () async {
      await (db.update(db.tracks)..where((r) => r.id.equals(song.id))).write(
        const TracksCompanion(album: Value('')),
      );
      song = (await db.libraryDao.listTracks()).firstWhere(
        (t) => t.id == song.id,
      );
      server.replies.add(
        FakeReply(200, [
          record(track: 'Blue Hour', artist: 'Ada North', plain: 'P'),
        ]),
      );
      final result = await service.lyricsFor(song);
      expect(result.plain, 'P');
      expect(server.requests.single.uri.path, '/api/search');
    });
  });

  group('misses', () {
    test('"none" is cached and asked online again after 30 days', () async {
      server.replies
        ..add(const FakeReply(404, {}))
        ..add(const FakeReply(200, []));
      expect((await service.lyricsFor(song)).kind, LyricsKind.none);
      expect((await cached())!.source, 'none');

      clock = clock.add(const Duration(days: 29));
      expect((await service.lyricsFor(song)).kind, LyricsKind.none);
      expect(server.requests, hasLength(2));

      clock = clock.add(const Duration(days: 2));
      server.replies.add(FakeReply(200, record(plain: 'Found later')));
      expect((await service.lyricsFor(song)).plain, 'Found later');
      expect(server.requests, hasLength(3));
    });

    test('a sidecar added after a miss is found without waiting', () async {
      server.replies
        ..add(const FakeReply(404, {}))
        ..add(const FakeReply(200, []));
      await service.lyricsFor(song);
      sidecar('${p.basenameWithoutExtension(song.path)}.lrc', '[00:01.00]New');
      expect((await service.lyricsFor(song)).source, LyricsSource.lrcFile);
    });

    test('LRCLIB out of reach: none, marked offline, not cached', () async {
      server.replies.add(const FakeReply.offline());
      final result = await service.lyricsFor(song);
      expect(result.kind, LyricsKind.none);
      expect(result.offline, isTrue);
      expect(await cached(), isNull);
    });

    test('Retry skips the cache', () async {
      server.replies.add(FakeReply(200, record(plain: 'Old')));
      await service.lyricsFor(song);
      server.replies.add(FakeReply(200, record(synced: '[00:01.00]New')));
      final result = await service.lyricsFor(song, retry: true);
      expect(result.lines.single.text, 'New');
    });
  });

  group('Add lyrics file (UX-07)', () {
    test("a picked file is kept as the song's lyrics", () async {
      final picked = File(p.join(dir.path, 'elsewhere', 'words.lrc'))
        ..createSync(recursive: true)
        ..writeAsStringSync('[00:02.00]Picked');
      final result = await service.importFile(song, picked.path);
      expect(result!.lines.single.text, 'Picked');
      expect(result.source, LyricsSource.lrcFile);
      expect((await cached())!.source, 'lrc_file');
      // Asked again later, the kept lyrics come back without LRCLIB.
      expect((await service.lyricsFor(song)).lines.single.text, 'Picked');
      expect(server.requests, isEmpty);
      // Nothing is written beside the song.
      expect(File(p.setExtension(song.path, '.lrc')).existsSync(), isFalse);
    });

    test('an empty or missing file gives null and keeps nothing', () async {
      final empty = File(p.join(dir.path, 'empty.txt'))
        ..writeAsStringSync('  ');
      expect(await service.importFile(song, empty.path), isNull);
      expect(
        await service.importFile(song, p.join(dir.path, 'gone.lrc')),
        isNull,
      );
      expect(await cached(), isNull);
    });
  });

  test('readEmbeddedLyrics reads a real FLAC LYRICS tag', () async {
    final flac = p.join(dir.path, 'tagged.flac');
    final run = await Process.run('ffmpeg', [
      '-nostdin', '-loglevel', 'error', '-y', '-f', 'lavfi', //
      '-i', 'sine=d=1', '-metadata', 'LYRICS=[00:00.50]Tagged', flac,
    ]);
    expect(run.exitCode, 0, reason: '${run.stderr}');
    expect(readEmbeddedLyrics(flac), '[00:00.50]Tagged');
  }, skip: _hasFfmpeg ? false : 'ffmpeg is not on PATH');
}

final bool _hasFfmpeg = () {
  try {
    return Process.runSync('ffmpeg', ['-version']).exitCode == 0;
  } on ProcessException {
    return false;
  }
}();
