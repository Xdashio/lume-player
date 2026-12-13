import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/application/sleep_timer.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

void main() {
  late FakeEngine engine;
  late ProviderContainer container;

  SleepTimerState timer() => container.read(sleepTimerProvider);
  SleepTimer notifier() => container.read(sleepTimerProvider.notifier);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();
  double volume() => container.read(playerControllerProvider).volume;

  /// Runs [body] in fake time with a fresh engine and container.
  void run(void Function(FakeAsync async) body) {
    fakeAsync((async) {
      final player = MockPlayer();
      when(player.dispose).thenAnswer((_) async {});
      engine = FakeEngine(player: player);
      container = ProviderContainer(
        overrides: [playerEngineProvider.overrideWithValue(engine)],
      )..read(sleepTimerProvider);
      async.flushMicrotasks();
      body(async);
      container.dispose();
      async.flushMicrotasks();
    });
  }

  void open(FakeAsync async) {
    engine.emit(EngineEvent.playlist(Playlist([Media('/v/a.mkv')])));
    async.flushMicrotasks();
  }

  test('counts down and shows whole seconds', () {
    run((async) {
      open(async);
      notifier().start(15);
      async.flushMicrotasks();
      expect(timer().mode, SleepMode.minutes);
      expect(timer().minutes, 15);
      expect(timer().remaining, const Duration(minutes: 15));
      async.elapse(const Duration(seconds: 61));
      expect(timer().remaining, const Duration(minutes: 13, seconds: 59));
      expect(calls().where((c) => c.startsWith('pause')), isEmpty);
    });
  });

  test('fades the last 10 s, pauses, then puts the volume back', () {
    run((async) {
      open(async);
      container.read(playerControllerProvider.notifier).setVolume(80);
      notifier().start(15);
      async
        ..flushMicrotasks()
        ..elapse(const Duration(minutes: 14, seconds: 50));
      expect(volume(), 80);

      async.elapse(const Duration(seconds: 5));
      expect(volume(), closeTo(40, 2));
      expect(calls().where((c) => c.startsWith('pause')), isEmpty);

      async.elapse(const Duration(seconds: 5));
      expect(calls().where((c) => c.startsWith('pause')), hasLength(1));
      expect(volume(), 80);
      expect(calls().last, 'setVolume([80.0])');
      expect(timer().active, isFalse);
      expect(timer().fired, isTrue);

      async.elapse(const Duration(minutes: 1));
      expect(calls().where((c) => c.startsWith('pause')), hasLength(1));
    });
  });

  test('turning it off during the fade restores the volume', () {
    run((async) {
      open(async);
      notifier().start(15);
      async
        ..flushMicrotasks()
        ..elapse(const Duration(minutes: 14, seconds: 55));
      expect(volume(), lessThan(60));
      notifier().cancel();
      async.flushMicrotasks();
      expect(volume(), 100);
      expect(timer(), const SleepTimerState.off());
      async.elapse(const Duration(seconds: 30));
      expect(calls().where((c) => c.startsWith('pause')), isEmpty);
    });
  });

  test('picking again starts the count over', () {
    run((async) {
      open(async);
      notifier().start(30);
      async.elapse(const Duration(minutes: 5));
      notifier().start(15);
      async.flushMicrotasks();
      expect(timer().remaining, const Duration(minutes: 15));
      async.elapse(const Duration(minutes: 14));
      expect(calls().where((c) => c.startsWith('pause')), isEmpty);
    });
  });

  test('End of file stops mpv at the end of this file and pauses', () {
    run((async) {
      open(async);
      notifier().startEndOfFile();
      async.flushMicrotasks();
      expect(timer().mode, SleepMode.endOfFile);
      expect(calls().last, 'setProperty([keep-open, always])');

      engine.emit(const EngineEvent.completed());
      async.flushMicrotasks();
      expect(calls(), contains('pause([])'));
      expect(calls().last, 'setProperty([keep-open, yes])');
      expect(timer().fired, isTrue);
    });
  });

  test('switching away from End of file restores keep-open', () {
    run((async) {
      open(async);
      notifier().startEndOfFile();
      async.flushMicrotasks();
      notifier().start(15);
      async.flushMicrotasks();
      expect(calls(), contains('setProperty([keep-open, yes])'));
      engine.emit(const EngineEvent.completed());
      async.flushMicrotasks();
      expect(calls(), isNot(contains('pause([])')));
      expect(timer().mode, SleepMode.minutes);
    });
  });

  test('closing the video turns the timer off', () {
    run((async) {
      open(async);
      notifier().start(15);
      async.flushMicrotasks();
      engine.emit(const EngineEvent.playlist(Playlist([])));
      async.flushMicrotasks();
      expect(timer().active, isFalse);
      async.elapse(const Duration(minutes: 20));
      expect(calls(), isNot(contains('pause([])')));
    });
  });
}
