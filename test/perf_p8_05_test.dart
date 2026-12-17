import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/perf_timer.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/video_colors.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

/// Keeps info lines in memory instead of a file.
class RecordingLog extends LoggingService {
  final lines = <String>[];

  @override
  Future<void> info(String service, String message) async =>
      lines.add('$service: $message');
}

const _tick = Duration(milliseconds: 20);

void main() {
  group('StartupTimer', () {
    test('lists the steps in order with their times', () {
      StartupTimer.start();
      StartupTimer.mark('database');
      StartupTimer.mark('first frame');
      expect(
        StartupTimer.summary(),
        matches(RegExp(r'^database \d+ ms, first frame \d+ ms$')),
      );
    });

    test('starting again forgets the earlier steps', () {
      StartupTimer.start();
      StartupTimer.mark('window');
      StartupTimer.start();
      expect(StartupTimer.summary(), isEmpty);
    });
  });

  group('OpenTimer', () {
    test('gives a time once per open', () {
      final timer = OpenTimer()..begin();
      expect(timer.finish(), isNotNull);
      expect(timer.finish(), isNull);
    });

    test('a cancelled open gives no time', () {
      final timer = OpenTimer()
        ..begin()
        ..cancel();
      expect(timer.finish(), isNull);
    });
  });

  group('FrameStats', () {
    test('sums up build and raster times, then starts over', () {
      final stats = FrameStats();
      for (final ms in [1, 2, 3, 4, 20]) {
        stats.add(buildUs: ms * 1000, rasterUs: ms * 2000);
      }
      expect(stats.count, 5);
      expect(
        stats.takeSummary(),
        '5 frames; build median 3.0 ms, 90% 20.0 ms, worst 20.0 ms; '
        'raster median 6.0 ms, 90% 40.0 ms, worst 40.0 ms',
      );
      expect(stats.takeSummary(), isNull);
    });
  });

  group('first frame of an open', () {
    late FakeEngine engine;
    late ProviderContainer container;
    late RecordingLog log;

    PlayerController controller() =>
        container.read(playerControllerProvider.notifier);

    setUp(() {
      final player = MockPlayer();
      when(player.dispose).thenAnswer((_) async {});
      engine = FakeEngine(player: player);
      log = RecordingLog();
      container = ProviderContainer(
        overrides: [
          playerEngineProvider.overrideWithValue(engine),
          loggingServiceProvider.overrideWithValue(log),
          playerServiceProvider.overrideWith(
            (ref) => PlayerService(
              engine,
              colorBackend: ColorBackend.filter,
              colorSyncDelay: const Duration(hours: 1),
            ),
          ),
        ],
      )..read(playerControllerProvider);
    });

    tearDown(() async {
      container.dispose();
      await engine.dispose();
    });

    Future<void> size(int w, int h) async {
      engine.emit(EngineEvent.size(w, h));
      await Future<void>.delayed(_tick);
    }

    test('a video open logs how long its first frame took, once', () async {
      await controller().open(['/films/a.mkv']);
      await size(0, 0);
      expect(log.lines, isEmpty);
      await size(1920, 1080);
      await size(1920, 800);
      expect(log.lines, [matches(RegExp(r'^open: first frame \d+ ms$'))]);
      expect(container.read(playerControllerProvider).width, 1920);
      expect(container.read(playerControllerProvider).height, 800);
    });

    test('music is not timed', () async {
      await controller().openMusic(['/music/a.mp3']);
      await size(1920, 1080);
      expect(log.lines, isEmpty);
    });
  });
}
