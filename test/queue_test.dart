import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' hide Playlist;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/queue/application/queue_store.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/media_kit_engine.dart' show mpvMoveTarget;
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState, Track;
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

import 'support/music_seed.dart';

class MockPlayer extends Mock implements Player {}

const _tick = Duration(milliseconds: 30);
const _afterSave = Duration(milliseconds: 700);

void main() {
  group('planMoves', () {
    void check(List<int> from, List<int> to) {
      final list = [...from];
      for (final (a, b) in planMoves(from, to)) {
        list.insert(b, list.removeAt(a));
      }
      expect(list, to, reason: '$from -> $to');
    }

    test('turns one order into the other', () {
      check([1, 2, 3, 4, 5], [1, 2, 3, 4, 5]);
      check([1, 2, 3, 4, 5], [5, 4, 3, 2, 1]);
      check([1, 2, 3, 4, 5], [1, 2, 5, 3, 4]);
      check([1, 2, 3, 4, 5], [3, 1, 2, 5, 4]);
      final random = math.Random(3);
      for (var n = 0; n < 50; n++) {
        final from = [for (var i = 0; i < 8; i++) i];
        check(from, [...from]..shuffle(random));
      }
    });

    test('leaves entries already in place alone', () {
      expect(planMoves([1, 2, 3], [1, 2, 3]), isEmpty);
      expect(planMoves([1, 2, 3, 4], [1, 2, 4, 3]), [(3, 2)]);
    });
  });

  test('mpvMoveTarget: one past the place when moving down', () {
    expect(mpvMoveTarget(0, 2), 3);
    expect(mpvMoveTarget(3, 1), 1);
  });

  late Directory dir;
  late AppDatabase db;
  late FakeEngine engine;
  late ProviderContainer container;
  late List<Track> songs;

  ProviderContainer makeContainer() => ProviderContainer(
    overrides: [
      playerEngineProvider.overrideWithValue(engine),
      appDatabaseProvider.overrideWithValue(db),
      mediaKeyHasherProvider.overrideWithValue(
        (path) async => 'key-${p.basename(path)}',
      ),
      thumbnailsDirProvider.overrideWith((ref) async => dir),
    ],
  );

  MusicPlayback music() => container.read(musicPlaybackProvider);
  MusicPlaybackController queue() =>
      container.read(musicPlaybackProvider.notifier);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();
  List<String> titles() => [for (final t in music().tracks) t.title];

  Future<void> emit(EngineEvent event) async {
    engine.emit(event);
    await Future<void>.delayed(_tick);
  }

  /// The player says it plays entry [index] of the queue.
  Future<void> nowAt(int index) => emit(
    EngineEvent.playlist(
      Playlist([for (final t in music().tracks) Media(t.path)], index: index),
    ),
  );

  setUp(() async {
    dir = Directory.systemTemp.createTempSync('lume_queue_');
    db = AppDatabase.forTesting();
    await seedLibrary(db);
    songs = await db.libraryDao.listTracks();
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = makeContainer();
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
    await db.close();
    dir.deleteSync(recursive: true);
  });

  /// Plays the first three songs from the second, then clears the calls.
  Future<void> playThree() async {
    await queue().play(songs.take(3).toList(), index: 1);
    await nowAt(1);
    engine.clearCalls();
  }

  test('play next puts the song after the current one, in the open '
      'playlist, without reopening it', () async {
    await playThree();
    await queue().playNext([songs[4]]);

    expect(titles(), ['Blue Hour', 'Amber', 'echo', 'Coastline']);
    expect(music().index, 1);
    expect(calls(), ['add([${songs[4].path}])', 'move([3, 2])']);
    expect(calls().where((c) => c.startsWith('open')), isEmpty);
  });

  test('add to queue puts songs at the end', () async {
    await playThree();
    await queue().addToQueue([songs[3], songs[4]]);

    expect(titles().last, 'echo');
    expect(music().tracks, hasLength(5));
    expect(calls(), ['add([${songs[3].path}])', 'add([${songs[4].path}])']);
  });

  test('play now puts the song next and plays it', () async {
    await playThree();
    await queue().playNow(songs[4]);

    expect(titles()[2], 'echo');
    expect(calls(), ['add([${songs[4].path}])', 'move([3, 2])', 'jump([2])']);
    await nowAt(2);
    expect(music().current, songs[4]);
  });

  test(
    'with nothing queued, play next and add to queue start playing',
    () async {
      await queue().addToQueue([songs[2]]);
      expect(music().current, songs[2]);
      expect(calls().last, 'open([[${songs[2].path}], 0])');
    },
  );

  test('moving songs keeps the current song playing', () async {
    await playThree();
    // Amber (playing, at 1) goes to the end.
    await queue().move(1, 2);
    expect(titles(), ['Blue Hour', 'Coastline', 'Amber']);
    expect(music().index, 2);
    expect(music().current, songs[1]);
    expect(calls(), ['move([1, 2])']);

    // The player reports the new place: still the same song.
    await nowAt(2);
    expect(music().index, 2);

    // A song from after it moves before it.
    await queue().addToQueue([songs[3]]);
    await queue().move(3, 0);
    expect(titles(), ['Driftwood', 'Blue Hour', 'Coastline', 'Amber']);
    expect(music().index, 3);
  });

  test(
    'an edit report that still shows the old place changes nothing',
    () async {
      await playThree();
      await queue().move(0, 2);
      expect(music().index, 0);
      // A position update before the player's new index arrives.
      await emit(const EngineEvent.position(Duration(seconds: 3)));
      expect(music().current, songs[1]);
    },
  );

  test('remove takes a song out; the playing one stays', () async {
    await playThree();
    await queue().remove(0);
    expect(titles(), ['Amber', 'Coastline']);
    expect(music().index, 0);
    expect(calls(), ['remove([0])']);

    engine.clearCalls();
    await queue().remove(0);
    expect(titles(), ['Amber', 'Coastline']);
    expect(calls(), isEmpty);
  });

  test('clear keeps only the song playing now', () async {
    await queue().play(songs, index: 2);
    await nowAt(2);
    engine.clearCalls();
    await queue().clear();

    expect(titles(), ['Coastline']);
    expect(music().index, 0);
    expect(calls(), [
      'remove([4])',
      'remove([3])',
      'remove([1])',
      'remove([0])',
    ]);
  });

  test('Undo after clear puts the songs back around the same song', () async {
    await queue().play(songs, index: 2);
    await nowAt(2);
    final before = titles();
    await queue().clear();
    await queue().addToQueue([songs[0]]);
    await queue().undoClear();
    // Back in their places; the song added since stays after them.
    expect(titles(), [...before, songs[0].title]);
    expect(music().index, 2);

    // A second Undo does nothing.
    await queue().undoClear();
    expect(titles(), hasLength(before.length + 1));
  });

  test('Undo after clear does nothing once another song plays', () async {
    await queue().play(songs, index: 2);
    await nowAt(2);
    await queue().clear();
    await queue().play([songs[4]]);
    await nowAt(0);
    await queue().undoClear();
    expect(titles(), [songs[4].title]);
  });

  test('shuffle mixes only what comes next, and turning it off brings '
      'back the order', () async {
    await queue().play(songs, index: 1);
    await nowAt(1);
    engine.clearCalls();

    await queue().toggleShuffle(random: math.Random(5));
    expect(music().shuffle, isTrue);
    expect(music().tracks.take(2), songs.take(2));
    expect(music().tracks.skip(2).toSet(), songs.skip(2).toSet());
    expect(calls(), everyElement(startsWith('move(')));

    // Played through the shuffled list as the player would.
    final mixed = [for (final t in music().tracks) t.path];
    expect(mixed, isNot([for (final t in songs) t.path]));

    await queue().toggleShuffle();
    expect(music().shuffle, isFalse);
    expect(music().tracks, songs);
    expect(music().index, 1);
  });

  test('shuffle still works after songs are taken out or moved', () async {
    await queue().play(songs);
    await nowAt(0);
    await queue().toggleShuffle(random: math.Random(1));
    await queue().toggleShuffle();
    await queue().remove(1);
    await nowAt(0);
    await queue().move(3, 1);
    await nowAt(0);

    await queue().toggleShuffle(random: math.Random(2));
    expect(music().shuffle, isTrue);
    await queue().toggleShuffle();
    expect(music().shuffle, isFalse);
    expect(music().tracks.length, 4);
  });

  test('the Shuffle button turns shuffle on; with it on, a picked song '
      'plays first', () async {
    await queue().play(songs, shuffle: true, random: math.Random(1));
    expect(music().shuffle, isTrue);

    await queue().play(songs, index: 3, random: math.Random(1));
    expect(music().shuffle, isTrue);
    expect(music().current, songs[3]);
    expect(music().index, 0);
  });

  test('repeat goes off, all, one, and reaches the player', () async {
    await playThree();
    await queue().cycleRepeat();
    await queue().cycleRepeat();
    await queue().cycleRepeat();
    expect(calls(), [
      'setRepeat([all])',
      'setRepeat([one])',
      'setRepeat([off])',
    ]);
    expect(music().repeat, QueueRepeat.off);
  });

  test('the same song twice: the player moving to the second copy moves '
      'the queue there', () async {
    await queue().play([songs[0], songs[1], songs[0]]);
    await nowAt(0);
    await nowAt(1);
    await nowAt(2);
    expect(music().index, 2);
    expect(music().current, songs[0]);
  });

  test('while a video has the player, edits wait for the music to come '
      'back', () async {
    await playThree();
    await container.read(playerControllerProvider.notifier).open([
      '/videos/a.mkv',
    ]);
    engine.clearCalls();

    await queue().addToQueue([songs[4]]);
    await queue().move(3, 0);
    expect(calls(), isEmpty);
    expect(titles(), ['echo', 'Blue Hour', 'Amber', 'Coastline']);
    expect(music().index, 2);

    await queue().toggle();
    expect(
      calls(),
      contains('open([${[for (final t in music().tracks) t.path]}, 2])'),
    );
  });

  test('the queue is saved and comes back paused at the same song and '
      'place', () async {
    await queue().play(songs.take(4).toList(), index: 2);
    await nowAt(2);
    await emit(const EngineEvent.duration(Duration(minutes: 4)));
    await emit(const EngineEvent.playing(true));
    await queue().setRepeat(QueueRepeat.all);
    // Pausing saves where it is.
    await emit(const EngineEvent.position(Duration(seconds: 42)));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await emit(const EngineEvent.playing(false));
    await Future<void>.delayed(_afterSave);

    final saved = await QueueStore(db).load();
    expect(saved!.trackIds, [for (final t in songs.take(4)) t.id]);
    expect(saved.index, 2);
    expect(saved.position, const Duration(seconds: 42));
    expect(saved.repeat, QueueRepeat.all);

    // The next launch.
    container.dispose();
    container = makeContainer();
    engine.clearCalls();
    await queue().restore();

    expect(music().current, songs[2]);
    expect(music().loaded, isFalse);
    expect(music().playing, isFalse);
    expect(music().resumeAt, const Duration(seconds: 42));
    expect(music().repeat, QueueRepeat.all);
    expect(calls(), isEmpty);

    await queue().toggle();
    expect(calls(), contains('setRepeat([all])'));
    expect(
      calls().last,
      'open([${[for (final t in songs.take(4)) t.path]}, 2])',
    );
    await nowAt(2);
    await emit(const EngineEvent.duration(Duration(minutes: 4)));
    expect(calls().last, 'seek([0:00:42.000000])');
  });

  test('songs gone from the library drop out of the saved queue', () async {
    await QueueStore(db).save(
      QueueSnapshot(
        trackIds: [songs[0].id, 999, songs[2].id],
        index: 1,
        position: const Duration(seconds: 10),
      ),
    );
    await queue().restore();

    expect(music().tracks, [songs[0], songs[2]]);
    // The song that was playing is gone: the next one waits, from the
    // start.
    expect(music().current, songs[2]);
    expect(music().resumeAt, isNull);
  });

  test('restore leaves music that already started alone', () async {
    await QueueStore(db).save(QueueSnapshot(trackIds: [songs[0].id], index: 0));
    await queue().play([songs[3]]);
    await queue().restore();
    expect(music().tracks, [songs[3]]);
  });

  group('a stale queue (UX-15)', () {
    final now = DateTime(2026, 12, 18, 21);

    Future<void> saveQueue({DateTime? playedAt}) => QueueStore(db).save(
      QueueSnapshot(
        trackIds: [songs[0].id, songs[1].id],
        index: 0,
        position: const Duration(seconds: 30),
        playedAt: playedAt,
      ),
    );

    test('played within a day comes back shown', () async {
      await saveQueue(playedAt: now.subtract(const Duration(hours: 23)));
      await queue().restore(now: now);

      expect(music().current, songs[0]);
      expect(music().hidden, isFalse);
    });

    test('played more than a day ago comes back hidden', () async {
      await saveQueue(playedAt: now.subtract(const Duration(hours: 25)));
      await queue().restore(now: now);

      expect(music().current, songs[0]);
      expect(music().hidden, isTrue);
    });

    test('saved before the time was kept comes back hidden', () async {
      await saveQueue();
      await queue().restore(now: now);

      expect(music().hidden, isTrue);
    });

    test('playing a hidden queue shows it again', () async {
      await saveQueue();
      await queue().restore(now: now);

      await queue().toggle();

      expect(music().hidden, isFalse);
      expect(music().loaded, isTrue);
    });

    test('adding to a hidden queue shows it again', () async {
      await saveQueue();
      await queue().restore(now: now);

      await queue().addToQueue([songs[3]]);

      expect(music().hidden, isFalse);
      expect(music().tracks.last, songs[3]);
    });

    test('playing saves when it last played', () async {
      await queue().play([songs[0]]);
      await nowAt(0);
      await emit(const EngineEvent.playing(true));
      await emit(const EngineEvent.playing(false));
      await Future<void>.delayed(_afterSave);

      final saved = await QueueStore(db).load();
      expect(saved!.playedAt, isNotNull);
      expect(
        DateTime.now().difference(saved.playedAt!),
        lessThan(const Duration(minutes: 1)),
      );
    });
  });

  group('close (UX-15)', () {
    test('takes the paused music away and stops the player', () async {
      await queue().play(songs.take(2).toList());
      await nowAt(0);
      await emit(const EngineEvent.duration(Duration(minutes: 3)));
      await emit(const EngineEvent.position(Duration(seconds: 50)));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      engine.clearCalls();

      await queue().close();

      expect(music().current, isNull);
      expect(calls(), ['stop([])']);
      final saved = await QueueStore(db).load();
      expect(saved!.trackIds, isEmpty);
    });

    test('does nothing while the music plays', () async {
      await queue().play(songs.take(2).toList());
      await nowAt(0);
      await emit(const EngineEvent.playing(true));

      await queue().close();

      expect(music().current, songs[0]);
    });

    test('undo brings it back waiting where it was', () async {
      await queue().play(songs.take(2).toList(), index: 1);
      await nowAt(1);
      await emit(const EngineEvent.duration(Duration(minutes: 3)));
      await emit(const EngineEvent.position(Duration(seconds: 50)));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await queue().close();

      await queue().undoClose();

      expect(music().tracks, songs.take(2).toList());
      expect(music().current, songs[1]);
      expect(music().loaded, isFalse);
      expect(music().resumeAt, const Duration(seconds: 50));
      expect((await QueueStore(db).load())!.trackIds, hasLength(2));
    });

    test('undo after other music started does nothing', () async {
      await queue().play([songs[0]]);
      await nowAt(0);
      await queue().close();
      await queue().play([songs[3]]);

      await queue().undoClose();

      expect(music().tracks, [songs[3]]);
    });

    test('a waiting queue closes without touching the player', () async {
      await QueueStore(db)
          .save(QueueSnapshot(trackIds: [songs[0].id], index: 0));
      await queue().restore();
      engine.clearCalls();

      await queue().close();

      expect(music().current, isNull);
      expect(calls(), isEmpty);
    });
  });

  group('next and previous', () {
    test('next goes on, and at the end only with repeat-all', () async {
      await playThree();
      expect(music().hasNext, isTrue);
      await queue().next();
      expect(calls(), ['jump([2])']);
      await nowAt(2);
      engine.clearCalls();

      expect(music().hasNext, isFalse);
      await queue().next();
      expect(calls(), isEmpty);

      await queue().setRepeat(QueueRepeat.all);
      engine.clearCalls();
      expect(music().hasNext, isTrue);
      await queue().next();
      expect(calls(), ['jump([0])']);
    });

    test(
      'previous starts the song again past 3 seconds, else goes back',
      () async {
        await playThree();
        await emit(const EngineEvent.duration(Duration(minutes: 3)));
        await emit(const EngineEvent.position(Duration(seconds: 20)));
        await Future<void>.delayed(const Duration(milliseconds: 300));
        engine.clearCalls();
        await queue().previous();
        expect(calls(), ['seek([0:00:00.000000])']);

        await emit(const EngineEvent.position(Duration(seconds: 1)));
        await Future<void>.delayed(const Duration(milliseconds: 300));
        engine.clearCalls();
        await queue().previous();
        expect(calls(), ['jump([0])']);
        await nowAt(0);
        engine.clearCalls();

        // The first song: back to its start, or the last with repeat-all.
        await queue().previous();
        expect(calls(), ['seek([0:00:00.000000])']);
        await queue().setRepeat(QueueRepeat.all);
        engine.clearCalls();
        await queue().previous();
        expect(calls(), ['jump([2])']);
      },
    );

    test('while the music waits, seek keeps the place for later', () async {
      await QueueStore(
        db,
      ).save(QueueSnapshot(trackIds: [for (final t in songs) t.id], index: 1));
      await queue().restore();
      engine.clearCalls();

      await queue().seek(const Duration(seconds: 30));
      expect(calls(), isEmpty);
      expect(music().resumeAt, const Duration(seconds: 30));

      // Previous past 3 seconds goes back to the start, still waiting.
      await queue().previous();
      expect(music().resumeAt, Duration.zero);
      expect(calls(), isEmpty);

      // Next opens the next song.
      await queue().next();
      expect(music().index, 2);
      expect(calls().last, startsWith('open('));
    });
  });
}
