import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/application/sleep_timer.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/panel/sleep_timer_page.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

void main() {
  late FakeEngine engine;
  late ProviderContainer container;

  setUp(() {
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [playerEngineProvider.overrideWithValue(engine)],
    );
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
  });

  PanelRow row(WidgetTester tester, String label) => tester.widget<PanelRow>(
    find.ancestor(of: find.text(label), matching: find.byType(PanelRow)),
  );

  Future<void> pump(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(800, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: FloatingPanel(home: panelHomePage(), semanticLabel: 'p'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('sleepTimerValue', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    expect(sleepTimerValue(const SleepTimerState.off(), l10n), isNull);
    expect(
      sleepTimerValue(
        const SleepTimerState.minutes(90, Duration(minutes: 89, seconds: 5)),
        l10n,
      ),
      '1:29:05',
    );
    expect(
      sleepTimerValue(const SleepTimerState.endOfFile(), l10n),
      'End of file',
    );
  });

  testWidgets('picking 15 min shows the countdown on page and home', (
    tester,
  ) async {
    await pump(tester);
    expect(row(tester, 'Sleep timer').value, 'Off');
    await tester.tap(find.text('Sleep timer'));
    await tester.pumpAndSettle();
    expect(row(tester, 'Off').selected, isTrue);

    await tester.tap(find.text('15 min'));
    await tester.pump(const Duration(seconds: 2));
    expect(row(tester, '15 min').selected, isTrue);
    expect(row(tester, '15 min').value, '14:58');
    expect(row(tester, 'Off').selected, isFalse);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(row(tester, 'Sleep timer').value, '14:57');

    await tester.tap(find.text('Sleep timer'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('Off'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(sleepTimerProvider).active, isFalse);
  });

  testWidgets('End of file is marked and tells mpv', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Sleep timer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End of file'));
    await tester.pumpAndSettle();
    expect(row(tester, 'End of file').selected, isTrue);
    expect(
      engine.calls.map((c) => c.toString()),
      contains('setProperty([keep-open, always])'),
    );
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(row(tester, 'Sleep timer').value, 'End of file');
  });
}
