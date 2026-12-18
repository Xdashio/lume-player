import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/media_session/application/media_session_controller.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/services/library_service.dart';
import 'package:lume/services/media_session/media_session_provider.dart';
import 'package:lume/services/media_session/media_session_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';

import 'support/fake_media_session_service.dart';

Track song(int id, String title, {String? artHash}) => Track(
  id: id,
  path: '/music/$title.mp3',
  folderId: 1,
  mtime: 1,
  title: title,
  artist: 'Ada North',
  albumArtist: 'Ada North',
  album: 'Night Lines',
  albumId: 1,
  artistId: 1,
  durationMs: 180000,
  hasEmbeddedLyrics: false,
  playCount: 0,
  artHash: artHash,
);

/// The queue in memory; records what the session asks for.
class FakeMusic extends MusicPlaybackController {
  FakeMusic(this.initial);

  final MusicPlayback initial;
  final asked = <String>[];

  @override
  MusicPlayback build() => initial;

  MusicPlayback get value => state;
  set value(MusicPlayback next) => state = next;

  @override
  Future<void> toggle() async => asked.add('toggle');

  @override
  Future<void> next() async => asked.add('next');

  @override
  Future<void> previous() async => asked.add('previous');

  @override
  Future<void> seek(Duration position) async =>
      asked.add('seek ${position.inSeconds}');
}

/// The player in memory; records what the session asks for.
class FakePlayer extends PlayerController {
  final asked = <String>[];

  @override
  PlayerState build() => const PlayerState();

  PlayerState get value => state;
  set value(PlayerState next) => state = next;

  @override
  Future<void> play() async => asked.add('play');

  @override
  Future<void> pause() async => asked.add('pause');

  @override
  Future<void> seek(Duration position) async =>
      asked.add('seek ${position.inSeconds}');
}

const _artDir = '/cache/art';
const _video = '/videos/Cool Film.mkv';

void main() {
  final blueHour = song(1, 'Blue Hour', artHash: 'abc');
  final amber = song(2, 'Amber');
  late FakeMediaSessionService session;
  late FakeMusic music;
  late FakePlayer player;
  late ProviderContainer container;

  ProviderContainer make({
    MusicPlayback queue = const MusicPlayback(),
    bool startFails = false,
  }) {
    session = FakeMediaSessionService(startFails: startFails);
    music = FakeMusic(queue);
    player = FakePlayer();
    // Built up front, so a test can set their state before start.
    return ProviderContainer(
        overrides: [
          mediaSessionServiceProvider.overrideWithValue(session),
          musicPlaybackProvider.overrideWith(() => music),
          playerControllerProvider.overrideWith(() => player),
          coverArtDirProvider.overrideWith((ref) async => _artDir),
        ],
      )
      ..read(musicPlaybackProvider)
      ..read(playerControllerProvider);
  }

  Future<void> start() =>
      container.read(mediaSessionControllerProvider.notifier).start();

  /// Lets the queued service calls and commands run.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  MusicPlayback playingMusic({int index = 0}) =>
      MusicPlayback(tracks: [blueHour, amber], index: index, loaded: true);

  PlayerState musicPlayer({bool playing = true, int seconds = 10}) =>
      PlayerState(
        media: '/music/Blue Hour.mp3',
        mode: PlaybackMode.music,
        playing: playing,
        position: Duration(seconds: seconds),
        duration: const Duration(minutes: 3),
      );

  PlayerState videoPlayer({bool playing = true, int seconds = 10}) =>
      PlayerState(
        media: _video,
        playing: playing,
        position: Duration(seconds: seconds),
        duration: const Duration(minutes: 90),
      );

  tearDown(() => container.dispose());

  group('what it shows', () {
    test('a song with its artist, album, cover and length', () async {
      container = make(queue: playingMusic());
      player.value = musicPlayer();
      await start();
      await settle();

      expect(session.started, isTrue);
      expect(
        session.published.single,
        const NowPlayingInfo(
          title: 'Blue Hour',
          artist: 'Ada North',
          album: 'Night Lines',
          artUri: 'file:///cache/art/abc.jpg',
          duration: Duration(minutes: 3),
          canSkip: true,
        ),
      );
      expect(session.playback.single, (
        playing: true,
        position: const Duration(seconds: 10),
      ));
    });

    test('a video by its file name, without skip or art', () async {
      container = make();
      player.value = videoPlayer();
      await start();
      await settle();

      expect(
        session.published.single,
        const NowPlayingInfo(
          title: 'Cool Film',
          duration: Duration(minutes: 90),
          canSkip: false,
        ),
      );
    });

    test('a new song is published when the queue moves on', () async {
      container = make(queue: playingMusic());
      player.value = musicPlayer();
      await start();
      music.value = playingMusic(index: 1);
      await settle();

      expect(session.published.map((i) => i.title), ['Blue Hour', 'Amber']);
      expect(session.published.last.artUri, isNull);
    });

    test(
      'music waiting after a launch shows paused where it goes on',
      () async {
        container = make(
          queue: MusicPlayback(
            tracks: [blueHour],
            index: 0,
            resumeAt: const Duration(seconds: 42),
          ),
        );
        await start();
        await settle();

        expect(session.published.single.title, 'Blue Hour');
        expect(session.playback.single, (
          playing: false,
          position: const Duration(seconds: 42),
        ));
      },
    );

    test('a queue hidden at launch is not shown', () async {
      container = make(
        queue: MusicPlayback(tracks: [blueHour], index: 0, hidden: true),
      );
      await start();
      await settle();

      expect(session.published, isEmpty);
      expect(session.clears, 1);
    });

    test('nothing open clears the session once', () async {
      container = make(queue: playingMusic());
      player.value = musicPlayer();
      await start();
      music.value = const MusicPlayback();
      player.value = const PlayerState();
      await settle();

      expect(session.shown.last, 'clear');
      expect(session.clears, 1);
    });

    test('nothing goes out before start', () async {
      container = make(queue: playingMusic())
        ..read(mediaSessionControllerProvider);
      player.value = musicPlayer();
      await settle();

      expect(session.shown, isEmpty);
    });

    test('a session that fails to start stays quiet', () async {
      container = make(queue: playingMusic(), startFails: true);
      player.value = musicPlayer();
      await start();
      player.value = musicPlayer(playing: false);
      await settle();

      expect(session.shown, isEmpty);
    });
  });

  group('playback state', () {
    test('play and pause go out at once', () async {
      container = make();
      player.value = videoPlayer();
      await start();
      player.value = videoPlayer(playing: false, seconds: 11);
      await settle();

      expect(session.playback.map((p) => p.playing), [true, false]);
    });

    test('the position goes out once a second while playing', () {
      fakeAsync((async) {
        container = make();
        player.value = videoPlayer(seconds: 0);
        start();
        async.flushMicrotasks();
        // Player ticks every 250 ms for 3 s.
        for (var ms = 250; ms <= 3000; ms += 250) {
          player.value = videoPlayer(seconds: 0)
              .copyWith(position: Duration(milliseconds: ms));
          async.elapse(const Duration(milliseconds: 250));
        }

        expect(session.playback, hasLength(4)); // At start, then 1 s, 2 s, 3 s.
        expect(session.playback.last.position, const Duration(seconds: 3));
        container.dispose();
      });
    });

    test('nothing ticks while paused', () {
      fakeAsync((async) {
        container = make();
        player.value = videoPlayer(playing: false);
        start();
        async
          ..flushMicrotasks()
          ..elapse(const Duration(seconds: 5));

        expect(session.playback, hasLength(1));
        container.dispose();
      });
    });

    test('a seek goes out at once', () async {
      container = make();
      player.value = videoPlayer(playing: false);
      await start();
      player.value = videoPlayer(playing: false, seconds: 600);
      await settle();

      expect(session.playback.last.position, const Duration(minutes: 10));
    });
  });

  group('OS requests', () {
    Future<void> send(MediaCommand command, [Duration? to]) async {
      session.send(command, to);
      await settle();
    }

    test('reach the music queue', () async {
      container = make(queue: playingMusic());
      player.value = musicPlayer();
      await start();

      await send(MediaCommand.play); // Already playing: nothing to do.
      await send(MediaCommand.pause);
      await send(MediaCommand.next);
      await send(MediaCommand.previous);
      await send(MediaCommand.seek, const Duration(seconds: 30));

      expect(music.asked, ['toggle', 'next', 'previous', 'seek 30']);
      expect(player.asked, isEmpty);
    });

    test('play brings back music that waits', () async {
      container = make(queue: MusicPlayback(tracks: [blueHour], index: 0));
      await start();

      await send(MediaCommand.play);
      await send(MediaCommand.stop); // Not playing: nothing to stop.

      expect(music.asked, ['toggle']);
    });

    test('reach the video player, and skip does nothing', () async {
      container = make(queue: playingMusic());
      player.value = videoPlayer();
      await start();

      await send(MediaCommand.play);
      await send(MediaCommand.pause);
      await send(MediaCommand.stop);
      await send(MediaCommand.next);
      await send(MediaCommand.previous);
      await send(MediaCommand.seek, const Duration(seconds: 90));

      expect(player.asked, ['play', 'pause', 'pause', 'seek 90']);
      expect(music.asked, isEmpty);
    });

    test('are ignored with nothing open', () async {
      container = make();
      await start();

      await send(MediaCommand.play);

      expect(player.asked, isEmpty);
      expect(music.asked, isEmpty);
    });
  });
}
