import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/equalizer/application/eq_controller.dart';
import 'package:lume/features/equalizer/presentation/eq_slider.dart';
import 'package:lume/features/equalizer/presentation/equalizer_dialog.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/eq_filter.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

/// docs/07 — Equalizer dialog: renders toggle, preset, preamp, 10 bands,
/// Reset; Ctrl+E wired via showEqualizerDialog.
void main() {
  late AppDatabase database;
  late FakeEngine engine;

  setUp(() {
    database = AppDatabase.forTesting();
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
  });

  tearDown(() {
    database.close();
  });

  Future<void> pumpDialog(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          playerEngineProvider.overrideWithValue(engine),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: lumeTheme(),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  showEqualizerDialog(context);
                });
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders title, toggle, preset, preamp, 10 bands, Reset', (
    tester,
  ) async {
    await pumpDialog(tester);

    final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold)));

    expect(find.text(l10n.equalizerTitle), findsOneWidget);
    expect(find.text(l10n.equalizerEnable), findsOneWidget);
    expect(find.text(l10n.equalizerPreset), findsOneWidget);
    expect(find.text(l10n.equalizerPreamp), findsOneWidget);
    expect(find.text(l10n.equalizerReset), findsOneWidget);

    // 10 band sliders.
    expect(find.byType(EqSlider), findsNWidgets(eqBandCount));

    // Flat preset selected by default.
    expect(find.text('Flat'), findsOneWidget);
  });

  testWidgets('toggling on applies af filter after debounce', (tester) async {
    await pumpDialog(tester);

    final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold)));

    // Turn on the equalizer.
    await tester.tap(find.text(l10n.equalizerEnable).first);
    await tester.pumpAndSettle();

    await tester.pump(EqController.debounceDelay);
    await tester.pumpAndSettle();

    final afCalls = engine.calls.where(
      (c) => c.method == 'setProperty' && c.args.first == 'af',
    );
    expect(afCalls, isNotEmpty);
  });

  testWidgets('the preset reads Custom once a band is moved', (tester) async {
    await pumpDialog(tester);
    final element = tester.element(find.byType(EqualizerDialog));
    final container = ProviderScope.containerOf(element);

    await tester.runAsync(
      () => container.read(eqControllerProvider.notifier).setPreset('Rock'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Rock'), findsOneWidget);

    await tester.runAsync(
      () => container.read(eqControllerProvider.notifier).setBand(0, 1),
    );
    await tester.pumpAndSettle();
    expect(find.text('Custom'), findsOneWidget);
  });

  testWidgets('Reset clears the filter', (tester) async {
    await pumpDialog(tester);

    final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold)));

    // Turn on the equalizer.
    await tester.tap(find.text(l10n.equalizerEnable).first);
    await tester.pumpAndSettle();
    await tester.pump(EqController.debounceDelay);
    await tester.pumpAndSettle();

    engine.clearCalls();

    // Reset.
    await tester.tap(find.text(l10n.equalizerReset));
    await tester.pumpAndSettle();
    await tester.pump(EqController.debounceDelay);
    await tester.pumpAndSettle();

    final afCalls = engine.calls.where(
      (c) => c.method == 'setProperty' && c.args.first == 'af',
    );
    expect(afCalls, isNotEmpty);
    expect(afCalls.last.args.last, equals(''));
  });

  testWidgets('the controls dim while it is off and light up when on', (
    tester,
  ) async {
    await pumpDialog(tester);
    double opacity() => tester
        .widget<AnimatedOpacity>(find.byKey(const Key('eq-controls')))
        .opacity;

    expect(opacity(), LumeOpacity.off);
    final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold)));
    await tester.tap(find.text(l10n.equalizerEnable));
    await tester.pumpAndSettle();
    expect(opacity(), 1);
    await tester.pump(EqController.debounceDelay);
    await tester.pumpAndSettle();
  });

  testWidgets('a preset is picked from the Lume menu and turns it on', (
    tester,
  ) async {
    await pumpDialog(tester);
    expect(find.byType(DropdownButton<String>), findsNothing);

    await tester.tap(find.byKey(const Key('eq-preset')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rock').last);
    await tester.pumpAndSettle();
    await tester.pump(EqController.debounceDelay);
    await tester.pumpAndSettle();

    final element = tester.element(find.byType(EqualizerDialog));
    final eq = ProviderScope.containerOf(element).read(eqControllerProvider);
    expect(eq.preset, 'Rock');
    expect(eq.enabled, isTrue);
    expect(find.text('Rock'), findsOneWidget);
  });

  testWidgets('Done closes the dialog; there is no Cancel', (tester) async {
    await pumpDialog(tester);
    final l10n = AppLocalizations.of(tester.element(find.byType(Scaffold)));
    expect(find.text(l10n.actionCancel), findsNothing);

    await tester.tap(find.byKey(const Key('eq-done')));
    await tester.pumpAndSettle();
    expect(find.byType(EqualizerDialog), findsNothing);
  });
}
