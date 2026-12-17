import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/settings/presentation/playback_section.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;
  late FakeEngine engine;

  setUp(() {
    db = AppDatabase.forTesting();
    engine = FakeEngine();
  });

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          playerEngineProvider.overrideWithValue(engine),
        ],
        child: MaterialApp(
          theme: lumeTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: PlaybackSettingsSection()),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
    await tester.runAsync(db.close);
  }

  Future<AppSettings> saved(WidgetTester tester) async {
    final result = await tester.runAsync(SettingsService(db).loadAll);
    return (result! as Success<AppSettings, Object>).value;
  }

  testWidgets('Hardware decoding starts at Fast; a change is saved and '
      'reaches mpv at once', (tester) async {
    await pump(tester);

    expect(find.text('PLAYBACK'), findsOneWidget);
    // The first choice in the section is Hardware decoding.
    SegmentedButton<String> choice() => tester.widget<SegmentedButton<String>>(
      find.byType(SegmentedButton<String>).first,
    );
    expect(choice().selected, {hwdecFast});

    await tester.tap(find.text('Off'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect((await saved(tester)).hwdec, hwdecOff);
    expect(choice().selected, {hwdecOff});
    expect(
      engine.calls.map((c) => c.toString()),
      contains('setProperty([hwdec, no])'),
    );

    await tester.tap(find.text('Compatible'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect((await saved(tester)).hwdec, hwdecCompatible);
    expect(
      engine.calls.map((c) => c.toString()),
      contains('setProperty([hwdec, auto-copy-safe])'),
    );
    await close(tester);
  });

  testWidgets('seek step, resume and default speed are saved', (tester) async {
    await pump(tester);

    await tester.tap(find.text('30 s'));
    await tester.tap(find.text('Never'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('settings-default-speed')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5×').last);
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    final settings = await saved(tester);
    expect(settings.seekStepS, 30);
    expect(settings.resume, 'never');
    expect(settings.defaultSpeed, 1.5);
    expect(find.text('1.5×'), findsOneWidget);
    await close(tester);
  });

  test('a value saved some other way shows as Fast', () {
    expect(hwdecChoice('auto'), hwdecFast);
    expect(hwdecChoice('auto-safe'), hwdecFast);
    expect(hwdecChoice('auto-copy-safe'), hwdecCompatible);
    expect(hwdecChoice('no'), hwdecOff);
  });

  test('the decoder report reads mpv, with ? for what it lacks', () async {
    engine.properties.addAll({
      'hwdec': 'auto-safe',
      'hwdec-current': 'vaapi',
      'video-codec': 'h264',
      'frame-drop-count': '3',
    });
    final report = await PlayerService(engine).videoDecoderReport();
    expect(
      report,
      'hwdec=auto-safe in-use=vaapi codec=h264 vo=? dropped=3 '
      'decoder-dropped=?',
    );
  });
}
