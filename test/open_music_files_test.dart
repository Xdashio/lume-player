import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' hide Playlist;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/open_files/application/loose_tracks.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/queue/application/queue_store.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState, Track;
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

import 'support/music_seed.dart';

class MockPlayer extends Mock implements Player {}

/// Music files opened by path (docs/07 — Opening music files).
void main() {
  late Directory dir;
  late AppDatabase db;
  late FakeEngine engine;
  late ProviderContainer container;

  OpenFilesController opener() =>
      container.read(openFilesControllerProvider.notifier);
  MusicPlayback music() => container.read(musicPlaybackProvider);

  String file(String name) {
    final f = File(p.join(dir.path, name))..writeAsStringSync('not audio');
    return f.path;
  }

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('lume_open_music_');
    db = AppDatabase.forTesting();
    await seedLibrary(db);
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        appDatabaseProvider.overrideWithValue(db),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
    await db.close();
    dir.deleteSync(recursive: true);
  });

  test('a song outside the library plays, titled by its file name', () async {
    final song = file('Night Drive.flac');
    final result = await opener().openPaths([song]);

    expect(result.valueOrNull, OpenOutcome.music);
    expect(music().tracks.single.path, song);
    expect(music().tracks.single.title, 'Night Drive');
    expect(music().tracks.single.isLoose, isTrue);
    expect(music().loaded, isTrue);
    // A song is not a video: the player page doesn't open.
    expect(container.read(openFilesControllerProvider), 0);
  });

  test('a song in the library plays as its library row', () async {
    final song = file('Blue Hour.mp3');
    final row = (await db.libraryDao.listTracks()).first;
    await (db.update(db.tracks)..where((t) => t.id.equals(row.id))).write(
      TracksCompanion(path: Value(song)),
    );

    await opener().openPaths([song]);

    expect(music().tracks.single.id, row.id);
    expect(music().tracks.single.isLoose, isFalse);
  });

  test('several songs keep their order', () async {
    final a = file('b.mp3');
    final b = file('a.ogg');
    await opener().openPaths([a, b]);

    expect([for (final t in music().tracks) t.path], [a, b]);
    expect(music().tracks[0].id, isNot(music().tracks[1].id));
  });

  test('a video among the songs wins', () async {
    final video = file('film.mkv');
    final result = await opener().openPaths([file('song.mp3'), video]);

    expect(result.valueOrNull, OpenOutcome.video);
    expect(music().tracks, isEmpty);
  });

  test('mp4 opens as video, not music', () async {
    final result = await opener().openPaths([file('clip.mp4')]);

    expect(result.valueOrNull, OpenOutcome.video);
  });

  test('songs outside the library are left out of the saved queue', () async {
    final library = (await db.libraryDao.listTracks()).take(2).toList();
    final loose = file('loose.flac');
    final tracks = await tracksForFiles(db.libraryDao, [loose]);
    await container.read(musicPlaybackProvider.notifier).play([
      library[0],
      tracks.single,
      library[1],
    ], index: 2);

    await container.read(musicPlaybackProvider.notifier).save();
    final saved = await QueueStore(db).load();

    expect(saved!.trackIds, [library[0].id, library[1].id]);
    expect(saved.index, 1);
  });
}
