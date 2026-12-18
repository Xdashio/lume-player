import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/panel/playback_page.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

void main() {
  late FakeEngine engine;
  late ProviderContainer container;
  late List<String> messages;

  PlayerState read() => container.read(playerControllerProvider);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  setUp(() {
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [playerEngineProvider.overrideWithValue(engine)],
    );
    messages = [];
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
  });

  /// The panel open on the Playback page, inside the player's shortcuts,
  /// with a loaded 10-minute video.
  Future<void> pump(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(800, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PlayerShortcuts(
              onMessage: messages.add,
              onToggleFullscreen: () {},
              isFullscreen: false,
              isPanelOpen: true,
              child: Center(
                child: FloatingPanel(
                  home: panelHomePage(),
                  semanticLabel: 'Player settings',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    engine.emit(const EngineEvent.duration(Duration(minutes: 10)));
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('Playback settings'));
    await tester.pumpAndSettle();
    engine.clearCalls();
  }

  testWidgets('shows speed, zoom, volume boost and Modify colors', (
    tester,
  ) async {
    await pump(tester);
    for (final text in [
      'Speed',
      '0.5',
      '0.75',
      '1.25',
      '1.5',
      '2',
      'Zoom',
      'Original',
      'Fill',
      'Stretch',
      'Volume boost',
      '100%',
      '600%',
      'Modify colors',
    ]) {
      expect(find.text(text), findsWidgets, reason: text);
    }
  });

  testWidgets('speed segments set the rate', (tester) async {
    await pump(tester);
    await tester.tap(find.text('1.5'));
    await tester.pump();
    expect(read().speed, 1.5);
    await tester.tap(find.text('1.25'));
    await tester.pump();
    expect(calls(), ['setRate([1.5])', 'setRate([1.25])']);
    final semantics = tester.ensureSemantics();
    expect(find.bySemanticsLabel('1.25x'), findsWidgets);
    semantics.dispose();
  });

  testWidgets('double-click the speed to type a custom one', (tester) async {
    await pump(tester);

    Future<void> type(String text) async {
      final value = find.text('${formatSpeed(read().speed)}x').first;
      await tester.tap(value);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(value);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), text);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    await type('1.3');
    expect(read().speed, 1.3);
    expect(find.text('1.3x'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await type('9');
    expect(read().speed, 4);

    await type('abc');
    expect(read().speed, 4);
  });

  testWidgets('keys type into the speed box instead of seeking', (
    tester,
  ) async {
    await pump(tester);
    final value = find.text('1x').first;
    await tester.tap(value);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(value);
    await tester.pumpAndSettle();
    expect(isTyping(), isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.digit5);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyG);
    await tester.pump();
    expect(calls(), isEmpty);
    expect(messages, isEmpty);

    // Esc leaves the box without changing the speed.
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(read().speed, 1);
  });

  testWidgets('zoom segments set the zoom', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Fill'));
    await tester.pump();
    expect(read().zoom, ZoomMode.fill);
    await tester.tap(find.text('Stretch'));
    await tester.pump();
    expect(read().zoom, ZoomMode.stretch);

    // The home tile shows it.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Stretch'), findsOneWidget);
  });

  testWidgets('volume boost shows the value and resets', (tester) async {
    await pump(tester);
    await container.read(playerControllerProvider.notifier).setVolumeBoost(300);
    await tester.pump();
    expect(find.text('300%'), findsOneWidget);

    await tester.tap(find.byTooltip('Reset to 100%'));
    await tester.pump();
    expect(read().volumeBoost, 100);
  });

  testWidgets('Modify colors opens its page', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Modify colors'));
    await tester.pumpAndSettle();
    expect(find.text('Brightness'), findsOneWidget);
    expect(find.text('Reset all'), findsOneWidget);
  });

  test('parseSpeed', () {
    expect(parseSpeed('1.3'), 1.3);
    expect(parseSpeed('1,25x'), 1.25);
    expect(parseSpeed('0.01'), 0.1);
    expect(parseSpeed('12'), 4);
    expect(parseSpeed(''), isNull);
    expect(parseSpeed('0'), isNull);
    expect(parseSpeed('abc'), isNull);
  });
}
