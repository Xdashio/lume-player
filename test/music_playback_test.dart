import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' hide Playlist;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState, Track;
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

import 'support/music_seed.dart';

class MockPlayer extends Mock implements Player {}

/// Past the controller's 250 ms position throttle.
const _afterThrottle = Duration(milliseconds: 300);
const _tick = Duration(milliseconds: 30);

void main() {
  late Directory dir;
  late AppDatabase db;
  late FakeEngine engine;
  late ProviderContainer container;
  late List<Track> songs;

  MusicPlayback music() => container.read(musicPlaybackProvider);
  MusicPlaybackController controller() =>
      container.read(musicPlaybackProvider.notifier);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  Future<void> emit(EngineEvent event, {Duration wait = _tick}) async {
    engine.emit(event);
    await Future<void>.delayed(wait);
  }

  /// The player says it moved to [index] of [paths], [length] long.
  Future<void> nowAt(
    List<String> paths,
    int index, {
    Duration length = const Duration(minutes: 3),
  }) async {
    await emit(
      EngineEvent.playlist(
        Playlist([for (final x in paths) Media(x)], index: index),
      ),
    );
    await emit(EngineEvent.duration(length));
  }

  Future<void> position(Duration at) =>
      emit(EngineEvent.position(at), wait: _afterThrottle);

  Future<Track> row(int id) =>
      (db.select(db.tracks)..where((t) => t.id.equals(id))).getSingle();

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('lume_music_');
    db = AppDatabase.forTesting();
    await seedLibrary(db);
    songs = await db.libraryDao.listTracks();
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        appDatabaseProvider.overrideWithValue(db),
        mediaKeyHasherProvider.overrideWithValue(
          (path) async => 'key-${p.basename(path)}',
        ),
        thumbnailsDirProvider.overrideWith((ref) async => dir),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
    await db.close();
    dir.deleteSync(recursive: true);
  });

  List<String> paths([List<Track>? list]) => [
    for (final t in list ?? songs) t.path,
  ];

  test('playCountsAfter: half the song, at most 4 minutes', () {
    expect(
      playCountsAfter(const Duration(minutes: 3)),
      const Duration(seconds: 90),
    );
    expect(
      playCountsAfter(const Duration(minutes: 10)),
      const Duration(minutes: 4),
    );
    expect(playCountsAfter(Duration.zero), Duration.zero);
  });

  test('play opens the list as music at the chosen song, with no '
      'picture and the music settings', () async {
    await SettingsService(db).setMusicReplayGain('track');
    await SettingsService(db).setMusicGapless(false);

    await controller().play(songs, index: 2);

    expect(calls(), [
      'setProperty([replaygain, track])',
      'setProperty([gapless-audio, no])',
      'setRepeat([off])',
      'setProperty([vid, no])',
      'open([${paths()}, 2])',
    ]);
    expect(container.read(playerControllerProvider).mode, PlaybackMode.music);
    expect(music().loaded, isTrue);
    expect(music().current, songs[2]);
  });

  test('opening a video turns the picture back on', () async {
    await controller().play(songs);
    engine.clearCalls();

    await container.read(playerControllerProvider.notifier).open([
      '/videos/a.mkv',
    ]);

    // A video plays once, whatever the queue's repeat.
    expect(calls(), [
      'setProperty([vid, auto])',
      'setRepeat([off])',
      'open([[/videos/a.mkv], 0])',
    ]);
    expect(container.read(playerControllerProvider).mode, PlaybackMode.video);
  });

  test('follows the player to the next song', () async {
    await controller().play(songs);
    await nowAt(paths(), 0);
    await emit(const EngineEvent.playing(true));
    expect(music().playing, isTrue);

    await nowAt(paths(), 1);

    expect(music().index, 1);
    expect(music().current, songs[1]);
  });

  test('a song counts as played once half of it has played', () async {
    await controller().play(songs);
    await nowAt(paths(), 0, length: const Duration(seconds: 4));

    await position(const Duration(seconds: 1));
    expect((await row(songs[0].id)).playCount, 0);

    await position(const Duration(seconds: 2));
    await position(const Duration(seconds: 3));
    final played = await row(songs[0].id);
    expect(played.playCount, 1);
    expect(played.lastPlayedAt, isNotNull);

    // The next song is a new play.
    await nowAt(paths(), 1, length: const Duration(seconds: 4));
    await position(const Duration(seconds: 3));
    expect((await row(songs[1].id)).playCount, 1);
    expect((await row(songs[0].id)).playCount, 1);
  });

  test('a song skipped before half of it plays is not counted', () async {
    await controller().play(songs);
    await nowAt(paths(), 0, length: const Duration(seconds: 10));
    await position(const Duration(seconds: 2));
    await nowAt(paths(), 1, length: const Duration(seconds: 10));

    expect((await row(songs[0].id)).playCount, 0);
  });

  test('toggle pauses and plays the music', () async {
    await controller().play(songs);
    await nowAt(paths(), 0);
    await emit(const EngineEvent.playing(true));
    engine.clearCalls();

    await controller().toggle();
    expect(calls(), ['pause([])']);

    await emit(const EngineEvent.playing(false));
    engine.clearCalls();
    await controller().toggle();
    expect(calls(), ['play([])']);
  });

  test('a video takes the player and the music waits where it was; '
      'toggle brings it back there', () async {
    await controller().play(songs);
    await nowAt(paths(), 1);
    await emit(const EngineEvent.playing(true));
    await position(const Duration(seconds: 40));

    await container.read(playerControllerProvider.notifier).open([
      '/videos/a.mkv',
    ]);
    expect(music().loaded, isFalse);
    expect(music().playing, isFalse);
    expect(music().resumeAt, const Duration(seconds: 40));
    expect(music().current, songs[1]);

    engine.clearCalls();
    await controller().toggle();
    expect(calls(), contains('setProperty([vid, no])'));
    expect(calls(), contains('open([${paths()}, 1])'));
    expect(music().loaded, isTrue);
    // Until the player is back at 0:40, that place is still the one shown.
    expect(music().resumeAt, const Duration(seconds: 40));

    await nowAt(paths(), 1);
    expect(calls().last, 'seek([0:00:40.000000])');

    await position(const Duration(seconds: 40));
    expect(music().resumeAt, isNull);
  });

  test('shuffle plays every song once, from the first of the new '
      'order', () async {
    await controller().play(songs, shuffle: true, random: math.Random(7));

    final order = music().tracks;
    expect(order.toSet(), songs.toSet());
    expect(order, isNot(songs));
    expect(music().index, 0);
    expect(calls().last, 'open([${paths(order)}, 0])');
  });

  test('changing the music settings while music plays reaches the '
      'player', () async {
    await controller().play(songs);
    engine.clearCalls();

    await container
        .read(appSettingsControllerProvider.notifier)
        .setMusicReplayGain('off');
    await Future<void>.delayed(_tick);

    expect(calls(), contains('setProperty([replaygain, off])'));
  });

  test('music is not kept in video history, and a video playing before '
      'it keeps its place', () async {
    container.read(watchSessionProvider);
    final video = File(p.join(dir.path, 'a.mkv'))..writeAsStringSync('x');
    await container.read(playerControllerProvider.notifier).open([video.path]);
    await nowAt([video.path], 0);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await emit(const EngineEvent.playing(true));
    await position(const Duration(seconds: 70));

    await controller().play(songs);
    await nowAt(paths(), 0);
    await position(const Duration(seconds: 5));
    await Future<void>.delayed(const Duration(milliseconds: 100));

    final rows = await db.select(db.mediaFiles).get();
    expect(rows.map((r) => r.path), [video.path]);
    expect(rows.single.lastPositionMs, 70000);
  });
}
