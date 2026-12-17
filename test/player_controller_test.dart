import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/video_colors.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

class MockPlayer extends Mock implements Player {}

/// Comfortably past one throttle window.
const _afterThrottle = Duration(milliseconds: 300);
const _tick = Duration(milliseconds: 20);

void main() {
  late FakeEngine engine;
  late ProviderContainer container;

  PlayerState read() => container.read(playerControllerProvider);
  PlayerController controller() =>
      container.read(playerControllerProvider.notifier);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  Future<void> emit(EngineEvent event, {Duration wait = _tick}) async {
    engine.emit(event);
    await Future<void>.delayed(wait);
  }

  setUp(() {
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        // Pin the Linux color path so the calls are the same on every OS.
        playerServiceProvider.overrideWith(
          (ref) => PlayerService(
            engine,
            colorBackend: ColorBackend.filter,
            colorSyncDelay: const Duration(hours: 1),
          ),
        ),
      ],
    );
    // Build the controller so it subscribes before any event is emitted.
    read();
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
  });

  group('state', () {
    test('starts with defaults', () {
      expect(read(), const PlayerState());
      expect(read().isLoaded, isFalse);
      expect(read().progress, 0);
    });

    test('duration, playing, volume, rate, size, error, subDelay', () async {
      await emit(const EngineEvent.duration(Duration(minutes: 10)));
      await emit(const EngineEvent.playing(true));
      await emit(const EngineEvent.volume(80));
      await emit(const EngineEvent.rate(1.5));
      await emit(const EngineEvent.size(1920, 1080));
      await emit(const EngineEvent.subDelay(0.5));

      final s = read();
      expect(s.duration, const Duration(minutes: 10));
      expect(s.isLoaded, isTrue);
      expect(s.playing, isTrue);
      expect(s.volume, 80);
      expect(s.speed, 1.5);
      expect((s.width, s.height), (1920, 1080));
      expect(s.error, isNull);
      expect(s.subDelay, 0.5);
    });

    // Real time: the controller listens outside any fake zone.
    final pastGrace = openFailGrace + const Duration(milliseconds: 150);

    test('an error before the file loads is a failed open (P8-06)', () async {
      await emit(const EngineEvent.error('vd: could not open codec'));
      expect(read().openFailed, isFalse, reason: 'grace period');
      await Future<void>.delayed(pastGrace);
      expect(read().openFailed, isTrue);
      expect(read().error, 'vd: could not open codec');
    });

    test('an error followed by a duration is not a failure', () async {
      await emit(const EngineEvent.error('ao: no audio device'));
      await emit(const EngineEvent.duration(Duration(minutes: 3)));
      await Future<void>.delayed(pastGrace);
      expect(read().openFailed, isFalse);
      expect(read().error, isNull);
    });

    test('an error once the file plays is only logged', () async {
      await emit(const EngineEvent.duration(Duration(minutes: 3)));
      await emit(const EngineEvent.error('stream: read error'));
      await Future<void>.delayed(pastGrace);
      expect(read().error, isNull);
      expect(read().openFailed, isFalse);
    });

    test('completed stops playing', () async {
      await emit(const EngineEvent.playing(true));
      await emit(const EngineEvent.completed());
      expect(read().playing, isFalse);
    });

    test('track event sets selected audio and subtitle ids', () async {
      await emit(
        EngineEvent.track(
          Track(
            audio: const AudioTrack('2', null, null),
            subtitle: SubtitleTrack.no(),
          ),
        ),
      );
      expect(read().selectedAudioId, '2');
      expect(read().selectedSubtitleId, 'no');
    });

    test('playlist event sets the current media, in native form', () async {
      // On Windows media_kit reports `D:/b.mkv`; the state keeps `D:\b.mkv`.
      final root = p.rootPrefix(Directory.current.path);
      final a = p.join(root, 'a.mkv');
      final b = p.join(root, 'b.mkv');
      await emit(
        EngineEvent.playlist(Playlist([Media(a), Media(b)], index: 1)),
      );
      expect(read().media, b);

      await emit(const EngineEvent.playlist(Playlist([])));
      expect(read().media, isNull);
    });
  });

  group('throttle', () {
    test('position and buffer arrive together after one window', () async {
      engine
        ..emit(const EngineEvent.position(Duration(seconds: 10)))
        ..emit(const EngineEvent.buffer(0.2))
        ..emit(const EngineEvent.position(Duration(seconds: 12)))
        ..emit(const EngineEvent.buffer(0.3));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(read().position, Duration.zero);
      expect(read().buffered, 0);

      await Future<void>.delayed(_afterThrottle);
      expect(read().position, const Duration(seconds: 12));
      expect(read().buffered, 0.3);
    });

    test('at most 4 position updates per second', () async {
      var updates = 0;
      container.listen(
        playerControllerProvider.select((s) => s.position),
        (_, _) => updates++,
      );

      var ms = 0;
      final ticker = Timer.periodic(_tick, (_) {
        engine.emit(EngineEvent.position(Duration(milliseconds: ms += 20)));
      });
      await Future<void>.delayed(const Duration(seconds: 1));
      ticker.cancel();
      await Future<void>.delayed(_afterThrottle);

      // 4 in the second, plus one trailing flush.
      expect(updates, inInclusiveRange(3, 5));
    });

    test('buffer is clamped to 0–1', () async {
      await emit(const EngineEvent.buffer(1.7), wait: _afterThrottle);
      expect(read().buffered, 1);
    });

    test('progress follows position', () async {
      await emit(const EngineEvent.duration(Duration(seconds: 100)));
      await emit(
        const EngineEvent.position(Duration(seconds: 50)),
        wait: _afterThrottle,
      );
      expect(read().progress, 0.5);
    });
  });

  group('actions go through PlayerService', () {
    test('open sends the playlist; an empty list sends nothing', () async {
      await controller().open([]);
      expect(calls(), isEmpty);

      await controller().open(['/a.mkv', '/b.mkv']);
      expect(calls(), ['open([[/a.mkv, /b.mkv], 0])']);
    });

    test('stopVideo pauses, then stops and unloads the video', () async {
      // Nothing open: nothing to stop.
      await controller().stopVideo();
      expect(calls(), isEmpty);

      await controller().open(['/a.mkv']);
      await emit(EngineEvent.playlist(Playlist([Media('/a.mkv')])));
      await emit(const EngineEvent.playing(true));
      engine.clearCalls();

      await controller().stopVideo();
      await Future<void>.delayed(_tick);
      expect(calls(), ['pause([])', 'stop([])']);
      expect(read().media, isNull);
      expect(read().playing, isFalse);
    });

    test('stopVideo leaves music playing', () async {
      await controller().openMusic(['/song.flac']);
      await emit(EngineEvent.playlist(Playlist([Media('/song.flac')])));
      engine.clearCalls();

      await controller().stopVideo();
      expect(calls(), isEmpty);
    });

    test('addSubtitle loads and selects the file', () async {
      await controller().addSubtitle('/a.srt');
      expect(calls(), ['command([[sub-add, /a.srt, select]])']);
    });

    test('playOrPause plays when paused', () async {
      await controller().playOrPause();
      expect(calls(), ['play([])']);
    });

    test('playOrPause pauses when playing', () async {
      await emit(const EngineEvent.playing(true));
      await controller().playOrPause();
      expect(calls(), ['pause([])']);
    });

    test('seek shows the position at once and seeks', () async {
      await emit(const EngineEvent.duration(Duration(seconds: 100)));
      await controller().seek(const Duration(seconds: 25));
      expect(read().position, const Duration(seconds: 25));
      expect(calls(), ['seek([0:00:25.000000])']);
    });

    test('seek clamps to 0 and to the duration', () async {
      await emit(const EngineEvent.duration(Duration(seconds: 100)));
      await controller().seek(const Duration(seconds: 150));
      expect(read().position, const Duration(seconds: 100));
      await controller().seek(const Duration(seconds: -10));
      expect(read().position, Duration.zero);
      expect(calls(), ['seek([0:01:40.000000])', 'seek([0:00:00.000000])']);
    });

    test('a queued position does not undo a seek', () async {
      await emit(const EngineEvent.duration(Duration(seconds: 100)));
      engine.emit(const EngineEvent.position(Duration(seconds: 5)));
      await Future<void>.delayed(_tick);
      await controller().seek(const Duration(seconds: 60));
      await Future<void>.delayed(_afterThrottle);
      expect(read().position, const Duration(seconds: 60));
    });

    test('seekRelative ±10 moves locally and sends a relative seek', () async {
      await emit(const EngineEvent.duration(Duration(seconds: 100)));
      await emit(
        const EngineEvent.position(Duration(seconds: 95)),
        wait: _afterThrottle,
      );
      await controller().seekRelative(10);
      expect(read().position, const Duration(seconds: 100));
      await controller().seekRelative(-10);
      expect(read().position, const Duration(seconds: 90));
      expect(calls(), [
        'command([[seek, 10, relative]])',
        'command([[seek, -10, relative]])',
      ]);
    });

    test('volume boost: mpv volume uses the cube root of the boost', () {
      expect(mpvVolume(80, 100), 80);
      // 800% would be 2³: mpv volume doubles for 8× the loudness.
      expect(mpvVolume(50, 800), closeTo(100, 1e-9));
      expect(mpvVolume(100, 600), closeTo(181.71, 0.01));
      expect(userVolume(mpvVolume(70, 300), 300), closeTo(70, 1e-9));
      expect(userVolume(900, 100), 100);
    });

    test('setVolumeBoost sends the boosted volume and keeps the user '
        'volume', () async {
      await controller().setVolume(50);
      engine.clearCalls();
      await controller().setVolumeBoost(800);
      expect(read().volumeBoost, 600);
      await controller().setVolumeBoost(300);
      expect(read().volumeBoost, 300);
      expect(read().volume, 50);
      await controller().setVolumeBoost(50);
      expect(read().volumeBoost, 100);
      expect(calls(), [
        'setVolume([${mpvVolume(50, 600)}])',
        'setVolume([${mpvVolume(50, 300)}])',
        'setVolume([50.0])',
      ]);
    });

    test('setVolume applies the boost; mpv volume events read back the '
        'user volume', () async {
      await controller().setVolumeBoost(300);
      engine.clearCalls();
      await controller().setVolume(40);
      expect(calls(), ['setVolume([${mpvVolume(40, 300)}])']);
      await emit(EngineEvent.volume(mpvVolume(40, 300)));
      expect(read().volume, closeTo(40, 1e-9));
    });

    test(
      'setZoom changes state only; the video widget fits the picture',
      () async {
        controller().setZoom(ZoomMode.fill);
        expect(read().zoom, ZoomMode.fill);
        controller().setZoom(ZoomMode.stretch);
        expect(read().zoom, ZoomMode.stretch);
        expect(calls(), isEmpty);
      },
    );

    test('setColors sends the vf filter and clamps each value', () async {
      const filter =
          '@lumecolors:lavfi=[eq=brightness=0.5:contrast=1.5:saturation=1,'
          'hue=h=0]';
      await controller().setColors(
        const VideoColors(brightness: 50, contrast: 150),
      );
      expect(read().colors, const VideoColors(brightness: 50, contrast: 150));
      await controller().setColors(
        const VideoColors(brightness: 500, saturation: -20, hue: 400),
      );
      expect(
        read().colors,
        const VideoColors(brightness: 100, saturation: 0, hue: 180),
      );
      expect(calls(), [
        'setProperty([vf, $filter])',
        'command([[vf-command, lumecolors, brightness, 1, eq]])',
        'command([[vf-command, lumecolors, contrast, 1, eq]])',
        'command([[vf-command, lumecolors, saturation, 0, eq]])',
        'command([[vf-command, lumecolors, h, 180, hue]])',
      ]);
    });

    test('setColors with unchanged values sends nothing', () async {
      await controller().setColors(const VideoColors(hue: 30));
      engine.clearCalls();
      await controller().setColors(const VideoColors(hue: 30));
      expect(calls(), isEmpty);
    });

    test('resetColors removes the filter', () async {
      await controller().setColors(const VideoColors(saturation: 120));
      engine.clearCalls();
      await controller().resetColors();
      expect(read().colors.isDefault, isTrue);
      expect(calls(), ['setProperty([vf, ])']);
    });

    test('setVolume clamps to 0–100', () async {
      await controller().setVolume(150);
      expect(read().volume, 100);
      await controller().setVolume(-5);
      expect(read().volume, 0);
      expect(calls(), ['setVolume([100.0])', 'setVolume([0.0])']);
    });

    test('toggleMute flips mute', () async {
      await controller().toggleMute();
      expect(read().muted, isTrue);
      await controller().toggleMute();
      expect(read().muted, isFalse);
      expect(calls(), ['setProperty([mute, yes])', 'setProperty([mute, no])']);
    });

    test('selectAudioTrack switches and marks the track', () async {
      await controller().selectAudioTrack(2);
      expect(read().selectedAudioId, '2');
      expect(calls(), ['setAudioTrack([2])']);
    });

    test('setAudioDelay clamps to ±5 s and skips no-ops', () async {
      await controller().setAudioDelay(120);
      expect(read().audioDelayMs, 120);
      await controller().setAudioDelay(120);
      await controller().setAudioDelay(9000);
      expect(read().audioDelayMs, maxAudioDelayMs);
      await controller().setAudioDelay(-9000);
      expect(read().audioDelayMs, -maxAudioDelayMs);
      expect(calls(), [
        'setProperty([audio-delay, 0.155])',
        'setProperty([audio-delay, 5.035])',
        'setProperty([audio-delay, -4.965])',
      ]);
    });

    test('nudgeAudioDelay adds to the current delay', () async {
      await controller().nudgeAudioDelay(100);
      await controller().nudgeAudioDelay(-10);
      expect(read().audioDelayMs, 90);
    });

    test('setSubtitleDelay keeps ms; nudges round to 0.1 s', () async {
      await controller().setSubtitleDelay(1.23456);
      expect(read().subDelay, 1.235);
      await controller().nudgeSubtitleDelay(0.1);
      expect(read().subDelay, 1.3);
      await controller().nudgeSubtitleDelay(-1);
      expect(read().subDelay, 0.3);
      expect(calls(), [
        'setProperty([sub-delay, 1.235])',
        'setProperty([sub-delay, 1.3])',
        'setProperty([sub-delay, 0.3])',
      ]);
    });

    test('setRate clamps to 0.1–4', () async {
      await controller().setRate(8);
      expect(read().speed, 4);
      await controller().setRate(0.01);
      expect(read().speed, 0.1);
      await controller().setRate(1.5);
      expect(calls(), ['setRate([4.0])', 'setRate([0.1])', 'setRate([1.5])']);
    });
  });

  test('disposing the container stops listening to the engine', () async {
    container.dispose();
    engine.emit(const EngineEvent.playing(true));
    await Future<void>.delayed(_tick);
    // A fresh container must not throw or see the old event.
    container = ProviderContainer(
      overrides: [playerEngineProvider.overrideWithValue(engine)],
    );
    expect(read().playing, isFalse);
  });
}
