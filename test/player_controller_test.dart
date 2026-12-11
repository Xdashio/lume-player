import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

void main() {
  group('PlayerController', () {
    late FakeEngine engine;
    late MockPlayer mockPlayer;
    late PlayerController controller;

    setUp(() {
      mockPlayer = MockPlayer();
      when(() => mockPlayer.dispose()).thenAnswer((_) async {});
      engine = FakeEngine(player: mockPlayer);
      controller = PlayerController(engine);
    });

    tearDown(() async {
      controller.dispose();
      await engine.dispose();
    });

    test('initial state has defaults', () {
      expect(controller.position, equals(Duration.zero));
      expect(controller.duration, equals(Duration.zero));
      expect(controller.buffer, equals(0.0));
      expect(controller.playing, isFalse);
      expect(controller.volume, equals(100));
      expect(controller.rate, equals(1.0));
      expect(controller.isLoaded, isFalse);
      expect(controller.progress, equals(0.0));
    });

    test('updates position from engine event', () async {
      engine.emit(const EngineEvent.position(Duration(seconds: 30)));
      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(controller.position, equals(const Duration(seconds: 30)));
    });

    test('updates duration from engine event', () async {
      engine.emit(const EngineEvent.duration(Duration(minutes: 10)));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.duration, equals(const Duration(minutes: 10)));
      expect(controller.isLoaded, isTrue);
    });

    test('updates buffer from engine event', () async {
      engine.emit(const EngineEvent.buffer(0.75));
      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(controller.buffer, equals(0.75));
    });

    test('updates playing state from engine event', () async {
      engine.emit(const EngineEvent.playing(true));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.playing, isTrue);

      engine.emit(const EngineEvent.playing(false));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.playing, isFalse);
    });

    test('sets playing false on completed event', () async {
      engine.emit(const EngineEvent.playing(true));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(controller.playing, isTrue);

      engine.emit(const EngineEvent.completed());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.playing, isFalse);
    });

    test('updates volume from engine event', () async {
      engine.emit(const EngineEvent.volume(200));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.volume, equals(200));
    });

    test('updates rate from engine event', () async {
      engine.emit(const EngineEvent.rate(1.5));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.rate, equals(1.5));
    });

    test('updates tracks from engine event', () async {
      engine.emit(const EngineEvent.tracks(Tracks()));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.tracks, isNotNull);
    });

    test('updates track from engine event', () async {
      engine.emit(const EngineEvent.track(Track()));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.track, isNotNull);
    });

    test('updates size from engine event', () async {
      engine.emit(const EngineEvent.size(1920, 1080));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.width, equals(1920));
      expect(controller.height, equals(1080));
    });

    test('updates error from engine event', () async {
      engine.emit(const EngineEvent.error('test error'));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.error, equals('test error'));
    });

    test('updates playlist from engine event', () async {
      engine.emit(const EngineEvent.playlist(Playlist([])));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.playlist, isNotNull);
    });

    test('updates subDelay from engine event', () async {
      engine.emit(const EngineEvent.subDelay(0.5));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(controller.subDelay, equals(0.5));
    });

    test('seek updates local position immediately', () async {
      engine.emit(const EngineEvent.duration(Duration(seconds: 100)));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await controller.seek(const Duration(seconds: 25));

      expect(controller.position, equals(const Duration(seconds: 25)));
      // Verify engine.seek was called
      expect(engine.calls.any((c) => c.method == 'seek'), isTrue);
    });

    test('seek clamps to duration', () async {
      engine.emit(const EngineEvent.duration(Duration(seconds: 100)));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await controller.seek(const Duration(seconds: 150));

      expect(controller.position, equals(const Duration(seconds: 100)));
    });

    test('seek clamps to zero', () async {
      engine.emit(const EngineEvent.duration(Duration(seconds: 100)));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      await controller.seek(const Duration(seconds: -10));

      expect(controller.position, equals(Duration.zero));
    });

    test('seekRelative updates local position immediately', () async {
      engine
        ..emit(const EngineEvent.duration(Duration(seconds: 100)))
        ..emit(const EngineEvent.position(Duration(seconds: 30)));
      await Future<void>.delayed(const Duration(milliseconds: 250));

      await controller.seekRelative(10);

      expect(controller.position, equals(const Duration(seconds: 40)));
      // Verify engine.command was called
      expect(engine.calls.any((c) => c.method == 'command'), isTrue);
    });

    test('seekRelative clamps to duration', () async {
      engine
        ..emit(const EngineEvent.duration(Duration(seconds: 100)))
        ..emit(const EngineEvent.position(Duration(seconds: 95)));
      await Future<void>.delayed(const Duration(milliseconds: 250));

      await controller.seekRelative(10);

      expect(controller.position, equals(const Duration(seconds: 100)));
    });

    test('seekRelative clamps to zero', () async {
      engine
        ..emit(const EngineEvent.duration(Duration(seconds: 100)))
        ..emit(const EngineEvent.position(Duration(seconds: 5)));
      await Future<void>.delayed(const Duration(milliseconds: 250));

      await controller.seekRelative(-10);

      expect(controller.position, equals(Duration.zero));
    });

    test('throttles position updates', () async {
      engine.emit(const EngineEvent.duration(Duration(seconds: 100)));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Send multiple position updates rapidly
      engine
        ..emit(const EngineEvent.position(Duration(seconds: 10)))
        ..emit(const EngineEvent.position(Duration(seconds: 11)))
        ..emit(const EngineEvent.position(Duration(seconds: 12)));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Should not have updated yet (throttled)
      expect(controller.position, equals(Duration.zero));

      // Wait for throttle to fire
      await Future<void>.delayed(const Duration(milliseconds: 250));
      expect(controller.position, equals(const Duration(seconds: 12)));
    });

    test('throttles buffer updates', () async {
      engine.emit(const EngineEvent.duration(Duration(seconds: 100)));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Send multiple buffer updates rapidly
      engine
        ..emit(const EngineEvent.buffer(0.1))
        ..emit(const EngineEvent.buffer(0.2))
        ..emit(const EngineEvent.buffer(0.3));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // Should not have updated yet (throttled)
      expect(controller.buffer, equals(0.0));

      // Wait for throttle to fire
      await Future<void>.delayed(const Duration(milliseconds: 250));
      expect(controller.buffer, equals(0.3));
    });

    test('progress calculates correctly', () async {
      expect(controller.progress, equals(0.0));

      engine.emit(const EngineEvent.duration(Duration(seconds: 100)));
      await Future<void>.delayed(const Duration(milliseconds: 50));

      engine.emit(const EngineEvent.position(Duration(seconds: 50)));
      await Future<void>.delayed(const Duration(milliseconds: 250));

      expect(controller.progress, equals(0.5));
    });
  });
}
