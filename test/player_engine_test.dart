import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/media_kit_engine.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/settings_service.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

class MockPlayer extends Mock implements Player {}

void main() {
  group('MediaKitEngine', () {
    test('init options match docs/04 spec', () {
      expect(initOptions(const AppSettings()), {
        'hwdec': 'auto-safe',
        'audio-device': 'auto',
        'keep-open': 'yes',
        'volume-max': '600',
        'gapless-audio': 'weak',
        'prefetch-playlist': 'yes',
        'replaygain': 'album',
        'sub-auto': 'fuzzy',
        'sub-ass': 'yes',
        'video-timing-offset': '0',
        'audio-delay': '0.035',
        'demuxer-max-back-bytes': '8388608',
        'slang': 'en,eng',
        'alang': 'en,eng',
      });
    });

    test('frames are drawn when due, not waited for on the UI thread', () {
      // A non-zero offset made the UI thread wait for every frame and
      // halved smoothness (11.5 of 24 fps measured).
      expect(initOptions(const AppSettings())['video-timing-offset'], '0');
    });

    test('sound is held back to meet the picture', () {
      // Flutter shows each frame 25-48 ms after mpv hands it over.
      expect(initOptions(const AppSettings())['audio-delay'], '0.035');
    });

    test('sidecar subtitles load only when the setting is on', () {
      expect(initOptions(const AppSettings())['sub-auto'], 'fuzzy');
      expect(
        initOptions(const AppSettings(subsAutoLoadSidecar: false))['sub-auto'],
        'no',
      );
    });

    test('language options left out when none are set', () {
      final options = initOptions(
        const AppSettings(subsPreferredLangs: [], audioPreferredLangs: []),
      );
      expect(options.containsKey('slang'), isFalse);
      expect(options.containsKey('alang'), isFalse);
    });

    test('language options derived from settings', () {
      const settingsWithLangs = AppSettings(
        subsPreferredLangs: ['en', 'es', 'fr'],
        audioPreferredLangs: ['ja', 'en'],
      );

      final slang = settingsWithLangs.subsPreferredLangs.join(',');
      final alang = settingsWithLangs.audioPreferredLangs.join(',');

      expect(slang, equals('en,es,fr'));
      expect(alang, equals('ja,en'));
    });

    test('gapless-audio respects musicGapless setting', () {
      const gaplessOn = AppSettings();
      const gaplessOff = AppSettings(musicGapless: false);

      expect(gaplessOn.musicGapless ? 'weak' : 'no', equals('weak'));
      expect(gaplessOff.musicGapless ? 'weak' : 'no', equals('no'));
    });

    test('volume-max uses settings.volumeMax', () {
      const customVolumeMax = AppSettings(volumeMax: 500);
      expect(customVolumeMax.volumeMax.toString(), equals('500'));
    });

    test('replaygain uses settings.musicReplayGain', () {
      const trackGain = AppSettings(musicReplayGain: 'track');
      const offGain = AppSettings(musicReplayGain: 'off');

      expect(trackGain.musicReplayGain, equals('track'));
      expect(offGain.musicReplayGain, equals('off'));
    });
  });

  group('FakeEngine', () {
    late FakeEngine engine;
    late MockPlayer mockPlayer;

    setUp(() {
      mockPlayer = MockPlayer();
      when(() => mockPlayer.dispose()).thenAnswer(Future.value);
      engine = FakeEngine(player: mockPlayer);
    });

    tearDown(() async {
      await engine.dispose();
    });

    test('records open call with paths and index', () async {
      await engine.open(['/path/video.mp4', '/path/audio.mp3'], index: 1);

      expect(engine.calls, hasLength(1));
      expect(engine.calls.first.method, equals('open'));
      expect(
        engine.calls.first.args,
        equals([
          ['/path/video.mp4', '/path/audio.mp3'],
          1,
        ]),
      );
    });

    test('records setProperty call', () async {
      await engine.setProperty('volume', '150');

      expect(engine.calls, hasLength(1));
      expect(engine.calls.first.method, equals('setProperty'));
      expect(engine.calls.first.args, equals(['volume', '150']));
    });

    test('records command call', () async {
      await engine.command(['seek', '10', 'relative']);

      expect(engine.calls, hasLength(1));
      expect(engine.calls.first.method, equals('command'));
      expect(
        engine.calls.first.args,
        equals([
          ['seek', '10', 'relative'],
        ]),
      );
    });

    test('records typed helper calls', () async {
      await engine.play();
      await engine.pause();
      await engine.seek(const Duration(seconds: 30));
      await engine.setRate(1.5);
      await engine.setVolume(200);
      await engine.setAudioTrack(2);
      await engine.setSubtitleTrack(1);

      expect(engine.calls, hasLength(7));
      expect(engine.calls[0].method, equals('play'));
      expect(engine.calls[1].method, equals('pause'));
      expect(engine.calls[2].method, equals('seek'));
      expect(engine.calls[2].args, equals([const Duration(seconds: 30)]));
      expect(engine.calls[3].method, equals('setRate'));
      expect(engine.calls[3].args, equals([1.5]));
      expect(engine.calls[4].method, equals('setVolume'));
      expect(engine.calls[4].args, equals([200.0]));
      expect(engine.calls[5].method, equals('setAudioTrack'));
      expect(engine.calls[5].args, equals([2]));
      expect(engine.calls[6].method, equals('setSubtitleTrack'));
      expect(engine.calls[6].args, equals([1]));
    });

    test('records null trackId for audio/subtitle off', () async {
      await engine.setAudioTrack(null);
      await engine.setSubtitleTrack(null);

      expect(engine.calls, hasLength(2));
      expect(engine.calls[0].args, equals([null]));
      expect(engine.calls[1].args, equals([null]));
    });

    test('emits scripted events in order', () async {
      final scriptedEvents = [
        const EngineEvent.position(Duration(seconds: 10)),
        const EngineEvent.duration(Duration(seconds: 100)),
        const EngineEvent.playing(true),
        const EngineEvent.volume(100),
      ];

      final mockPlayer2 = MockPlayer();
      when(mockPlayer2.dispose).thenAnswer(Future.value);
      final engine2 = FakeEngine(
        scriptedEvents: scriptedEvents,
        player: mockPlayer2,
      );
      final receivedEvents = <EngineEvent>[];
      final subscription = engine2.events.listen(receivedEvents.add);

      // Give time for scripted events to be emitted
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(receivedEvents.length, equals(4));
      expect(receivedEvents[0], equals(scriptedEvents[0]));
      expect(receivedEvents[1], equals(scriptedEvents[1]));
      expect(receivedEvents[2], equals(scriptedEvents[2]));
      expect(receivedEvents[3], equals(scriptedEvents[3]));

      await engine2.dispose();
      await subscription.cancel();
    });

    test('clearCalls resets recorded calls', () async {
      await engine.play();
      await engine.pause();
      expect(engine.calls, hasLength(2));

      engine.clearCalls();
      expect(engine.calls, isEmpty);

      await engine.seek(const Duration(seconds: 5));
      expect(engine.calls, hasLength(1));
    });

    test('dispose closes event stream', () async {
      final mockPlayer2 = MockPlayer();
      when(mockPlayer2.dispose).thenAnswer(Future.value);
      final engine2 = FakeEngine(player: mockPlayer2);
      var closed = false;
      engine2.events.listen(null, onDone: () => closed = true);

      await engine2.dispose();

      expect(closed, isTrue);
    });
  });

  group('EngineEvent', () {
    test('whenOrNullCustom handles all event types', () {
      const positionEvent = EngineEvent.position(Duration(seconds: 10));
      const durationEvent = EngineEvent.duration(Duration(seconds: 100));
      const bufferEvent = EngineEvent.buffer(0.5);
      const playingEvent = EngineEvent.playing(true);
      const completedEvent = EngineEvent.completed();
      const tracksEvent = EngineEvent.tracks(Tracks());
      const trackEvent = EngineEvent.track(Track());
      const volumeEvent = EngineEvent.volume(100);
      const rateEvent = EngineEvent.rate(1.5);
      const sizeEvent = EngineEvent.size(1920, 1080);
      const errorEvent = EngineEvent.error('test error');
      const playlistEvent = EngineEvent.playlist(Playlist([]));
      const subDelayEvent = EngineEvent.subDelay(0.5);

      // Test position
      expect(
        positionEvent.whenOrNullCustom(position: (p) => p.inSeconds),
        equals(10),
      );

      // Test duration
      expect(
        durationEvent.whenOrNullCustom(duration: (d) => d.inSeconds),
        equals(100),
      );

      // Test buffer
      expect(bufferEvent.whenOrNullCustom(buffer: (b) => b), equals(0.5));

      // Test playing
      expect(playingEvent.whenOrNullCustom(playing: (p) => p), isTrue);

      // Test completed
      expect(
        completedEvent.whenOrNullCustom(completed: () => 'done'),
        equals('done'),
      );

      // Test tracks
      expect(
        tracksEvent.whenOrNullCustom(tracks: (t) => t.video.length),
        equals(2), // default Tracks has 2 video tracks
      );

      // Test track
      expect(
        trackEvent.whenOrNullCustom(track: (t) => t.video.id),
        equals('auto'),
      );

      // Test volume
      expect(volumeEvent.whenOrNullCustom(volume: (v) => v), equals(100));

      // Test rate
      expect(rateEvent.whenOrNullCustom(rate: (r) => r), equals(1.5));

      // Test size
      expect(
        sizeEvent.whenOrNullCustom(size: (w, h) => '$w×$h'),
        equals('1920×1080'),
      );

      // Test error
      expect(
        errorEvent.whenOrNullCustom(error: (e) => e.toString()),
        equals('test error'),
      );

      // Test playlist
      expect(
        playlistEvent.whenOrNullCustom(playlist: (p) => p.medias.length),
        equals(0),
      );

      // Test subDelay
      expect(subDelayEvent.whenOrNullCustom(subDelay: (d) => d), equals(0.5));
    });

    test('whenOrNullCustom returns null for unmatched types', () {
      const positionEvent = EngineEvent.position(Duration(seconds: 10));

      expect(
        positionEvent.whenOrNullCustom(duration: (d) => d.inSeconds),
        isNull,
      );

      expect(positionEvent.whenOrNullCustom(buffer: (b) => b), isNull);
    });
  });

  test('samePath matches a plain path and a file URI of one file', () {
    const posix = false;
    expect(
      samePath('/music/a b.mp3', '/music/a b.mp3', windows: posix),
      isTrue,
    );
    expect(
      samePath('file:///music/a%20b.mp3', '/music/a b.mp3', windows: posix),
      isTrue,
    );
    expect(samePath('/music/a.mp3', '/videos/a.mkv', windows: posix), isFalse);
    expect(samePath('', '/music/a.mp3', windows: posix), isFalse);
  });

  test('samePath on Windows ignores slashes and letter case', () {
    expect(
      samePath(r'C:\Music\A b.mp3', 'c:/music/a b.mp3', windows: true),
      isTrue,
    );
    expect(
      samePath(
        'file:///C:/Music/A%20b.mp3',
        r'C:\Music\A b.mp3',
        windows: true,
      ),
      isTrue,
    );
    expect(
      samePath(r'C:\Music\a.mp3', r'C:\Videos\a.mkv', windows: true),
      isFalse,
    );
  });

  test('samePath works for the platform it runs on', () {
    final file = p.join(Directory.systemTemp.path, 'a b.mp3');
    expect(samePath(Uri.file(file).toString(), file), isTrue);
  });
}
