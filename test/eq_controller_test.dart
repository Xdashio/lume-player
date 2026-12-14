import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/equalizer/application/eq_controller.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

/// docs/04 — Equalizer: controller debounce, preset loading, settings
/// persistence via eq.* keys.
void main() {
  late ProviderContainer container;
  late FakeEngine engine;
  late AppDatabase database;
  late SettingsService settings;

  setUp(() async {
    database = AppDatabase.forTesting();
    settings = SettingsService(database);
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);

    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        playerEngineProvider.overrideWithValue(engine),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    database.close();
  });

  group('setBand debounces then applies af', () {
    test('applies after debounceDelay with no intermediate calls', () async {
      final eq = container.read(eqControllerProvider.notifier);

      await eq.setEnabled(true);
      await eq.setBand(0, 6);

      // Nothing applied yet.
      expect(engine.calls.where((c) => c.method == 'setProperty'), isEmpty);

      await Future<void>.delayed(EqController.debounceDelay);

      final afCalls = engine.calls.where(
        (c) => c.method == 'setProperty' && c.args.first == 'af',
      );
      expect(afCalls, isNotEmpty);
      final afValue = afCalls.last.args.last as String;
      expect(afValue, contains('g=6'));
    });

    test('later change cancels previous debounce', () async {
      final eq = container.read(eqControllerProvider.notifier);

      await eq.setEnabled(true);
      await eq.setBand(0, 6);
      await eq.setBand(0, -6);

      await Future<void>.delayed(EqController.debounceDelay);

      final afCalls = engine.calls.where(
        (c) => c.method == 'setProperty' && c.args.first == 'af',
      );
      expect(afCalls, hasLength(1));
      final afValue = afCalls.last.args.last as String;
      expect(afValue, contains('g=-6'));
      expect(afValue, isNot(contains('g=6')));
    });

    test('disabled sends af empty string', () async {
      final eq = container.read(eqControllerProvider.notifier);

      await eq.setEnabled(true);
      await eq.setBand(0, 6);
      await Future<void>.delayed(EqController.debounceDelay);

      engine.clearCalls();
      await eq.setEnabled(false);
      await Future<void>.delayed(EqController.debounceDelay);

      final afCalls = engine.calls.where(
        (c) => c.method == 'setProperty' && c.args.first == 'af',
      );
      expect(afCalls.last.args.last, equals(''));
    });
  });

  group('setPreset', () {
    test('loads preset bands and preamp and applies them', () async {
      final eq = container.read(eqControllerProvider.notifier);

      await eq.setPreset('Bass Boost');
      await Future<void>.delayed(EqController.debounceDelay);

      final state = container.read(eqControllerProvider);
      expect(state.preset, equals('Bass Boost'));
      expect(state.bands[0], equals(6));
      expect(state.preamp, equals(0));

      final afCalls = engine.calls.where(
        (c) => c.method == 'setProperty' && c.args.first == 'af',
      );
      expect(afCalls, isNotEmpty);
    });

    test('Rock preset applies preamp', () async {
      final eq = container.read(eqControllerProvider.notifier);

      await eq.setEnabled(true);
      await eq.setPreset('Rock');
      await Future<void>.delayed(EqController.debounceDelay);

      final state = container.read(eqControllerProvider);
      expect(state.preset, equals('Rock'));
      expect(state.preamp, equals(2));

      final afCalls = engine.calls.where(
        (c) => c.method == 'setProperty' && c.args.first == 'af',
      );
      final afValue = afCalls.last.args.last as String;
      expect(afValue, contains('volume=2dB'));
    });
  });

  group('setPreamp', () {
    test('clamps to [-12, 12] and persists', () async {
      final eq = container.read(eqControllerProvider.notifier);

      await eq.setPreamp(20);
      await Future<void>.delayed(EqController.debounceDelay);

      final state = container.read(eqControllerProvider);
      expect(state.preamp, equals(12));

      final loaded = await settings.getEqPreamp();
      expect(loaded.valueOrNull, equals(12.0));
    });
  });

  group('reset', () {
    test('resets to Flat with no bands and no preamp', () async {
      final eq = container.read(eqControllerProvider.notifier);

      await eq.setEnabled(true);
      await eq.setBand(0, 6);
      await eq.setPreamp(3);
      await Future<void>.delayed(EqController.debounceDelay);

      engine.clearCalls();
      await eq.reset();
      await Future<void>.delayed(EqController.debounceDelay);

      final state = container.read(eqControllerProvider);
      expect(state.enabled, isFalse);
      expect(state.preset, equals('Flat'));
      expect(state.bands, equals(List<double>.filled(10, 0)));
      expect(state.preamp, equals(0));

      final afCalls = engine.calls.where(
        (c) => c.method == 'setProperty' && c.args.first == 'af',
      );
      expect(afCalls.last.args.last, equals(''));
    });
  });
}
