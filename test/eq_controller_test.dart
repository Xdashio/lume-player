import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/equalizer/application/eq_controller.dart';
import 'package:lume/services/eq_filter.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

/// docs/04 · Equalizer: the controller shows changes at once, applies
/// and saves them after the debounce, and restores them at launch.
void main() {
  late ProviderContainer container;
  late FakeEngine engine;
  late AppDatabase database;
  late SettingsService settings;

  setUp(() {
    database = AppDatabase.forTesting();
    settings = SettingsService(database);
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        playerEngineProvider.overrideWithValue(engine),
        // These tests check the lavfi `volume` preamp stage. Windows applies
        // the preamp through mpv's volume instead (player_service_test.dart
        // covers that), so pin the filter path on every OS.
        playerServiceProvider.overrideWith(
          (ref) => PlayerService(engine, preampByVolume: false),
        ),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await database.close();
  });

  EqController eq() => container.read(eqControllerProvider.notifier);
  EqState state() => container.read(eqControllerProvider);

  List<String> afValues() => [
    for (final c in engine.calls)
      if (c.method == 'setProperty' && c.args.first == 'af')
        c.args.last! as String,
  ];

  test('a change shows at once and reaches mpv only after the '
      'debounce', () async {
    final enabled = eq().setEnabled(enabled: true);
    final band = eq().setBand(0, 6);

    expect(state().enabled, isTrue);
    expect(state().bands.first, 6);
    expect(afValues(), isEmpty);

    await Future.wait([enabled, band]);
    expect(afValues(), hasLength(1));
    expect(afValues().single, contains('equalizer=f=31:t=o:w=1:g=6'));
  });

  test('quick changes settle into one af write with the last value', () async {
    await Future.wait([
      eq().setEnabled(enabled: true),
      eq().setBand(0, 6),
      eq().setBand(0, -6),
      eq().setBand(1, 3),
    ]);

    expect(afValues(), hasLength(1));
    expect(afValues().single, contains('f=31:t=o:w=1:g=-6'));
    expect(afValues().single, contains('f=62:t=o:w=1:g=3'));
  });

  test('bands and preamp are clamped and saved after the debounce', () async {
    await eq().setBand(2, 40);
    await eq().setPreamp(-20);

    expect(state().bands[2], eqBandMax);
    expect(state().preamp, eqPreampMin);
    expect((await settings.getEqBands()).valueOrNull?[2], eqBandMax);
    expect((await settings.getEqPreamp()).valueOrNull, eqPreampMin);
  });

  test('moving a slider makes the preset Custom', () async {
    await eq().setPreset('Rock');
    expect(state().preset, 'Rock');

    await eq().setBand(4, 2);
    expect(state().preset, eqCustomPreset);
    expect((await settings.getEqPreset()).valueOrNull, eqCustomPreset);
  });

  test('a preset brings its bands and its preamp to mpv', () async {
    await eq().setEnabled(enabled: true);
    await eq().setPreset('Bass Boost');

    expect(state().bands.take(4), [6, 6, 4, 2]);
    expect(state().preamp, -6);
    expect(afValues().last, startsWith('lavfi=[volume=-6dB,'));
  });

  test('turning it off clears the filter', () async {
    await eq().setEnabled(enabled: true);
    await eq().setBand(0, 6);
    engine.clearCalls();

    await eq().setEnabled(enabled: false);

    expect(afValues(), ['']);
    expect((await settings.getEqEnabled()).valueOrNull, isFalse);
  });

  test('Reset flattens, keeps the switch, and is saved', () async {
    await eq().setEnabled(enabled: true);
    await eq().setPreset('Rock');
    engine.clearCalls();

    await eq().reset();

    expect(state().enabled, isTrue);
    expect(state().preset, 'Flat');
    expect(state().bands, List<double>.filled(eqBandCount, 0));
    expect(state().preamp, 0);
    expect(afValues(), ['']);
    expect((await settings.getEqEnabled()).valueOrNull, isTrue);
    expect((await settings.getEqPreset()).valueOrNull, 'Flat');
    expect(
      (await settings.getEqBands()).valueOrNull,
      List<double>.filled(eqBandCount, 0),
    );
  });

  test(
    'moving a band, the preamp or picking a preset turns it on (UX-10)',
    () async {
      expect(state().enabled, isFalse);
      await eq().setBand(2, 3);
      expect(state().enabled, isTrue);

      await eq().setEnabled(enabled: false);
      await eq().setPreamp(-2);
      expect(state().enabled, isTrue);

      await eq().setEnabled(enabled: false);
      await eq().setPreset('Rock');
      expect(state().enabled, isTrue);
      expect(afValues().last, contains('equalizer'));
    },
  );

  test('restore puts the saved equalizer back on mpv at launch', () async {
    final saved = container.read(settingsServiceProvider);
    await saved.setEqEnabled(true);
    await saved.setEqPreset(eqCustomPreset);
    await saved.setEqBands([4, 0, 0, 0, 0, 0, 0, 0, 0, -2]);
    await saved.setEqPreamp(-4);

    await eq().restore();

    expect(state().enabled, isTrue);
    expect(state().preset, eqCustomPreset);
    expect(state().bands.first, 4);
    expect(afValues(), hasLength(1));
    expect(afValues().single, startsWith('lavfi=[volume=-4dB,'));
    expect(afValues().single, contains('f=16000:t=o:w=1:g=-2'));
  });

  test('restore with the equalizer off clears any filter', () async {
    await eq().restore();

    expect(state().enabled, isFalse);
    expect(afValues(), ['']);
  });
}
