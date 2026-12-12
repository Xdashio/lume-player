import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/widgets/lume_slider.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/video_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

void main() {
  late FakeEngine engine;
  late ProviderContainer container;

  PlayerState read() => container.read(playerControllerProvider);
  PlayerController controller() =>
      container.read(playerControllerProvider.notifier);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  setUp(() {
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        playerServiceProvider.overrideWith(
          (ref) => PlayerService(
            engine,
            colorBackend: ColorBackend.filter,
            colorSyncDelay: const Duration(milliseconds: 100),
          ),
        ),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
  });

  /// The panel open on Playback settings › Modify colors.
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
              child: FloatingPanel(
                home: panelHomePage(),
                semanticLabel: 'Player settings',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Playback settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Modify colors'));
    await tester.pumpAndSettle();
    engine.clearCalls();
  }

  TextButton resetAll(WidgetTester tester) =>
      tester.widget<TextButton>(find.widgetWithText(TextButton, 'Reset all'));

  testWidgets('shows four sliders at their defaults; Reset all is off', (
    tester,
  ) async {
    await pump(tester);
    for (final label in ['Brightness', 'Contrast', 'Saturation', 'Hue']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('0°'), findsOneWidget);
    expect(find.text('-180°'), findsOneWidget);
    expect(find.text('200%'), findsNWidgets(2));
    expect(find.byIcon(LucideIcons.rotateCcw), findsNothing);
    expect(resetAll(tester).onPressed, isNull);
  });

  testWidgets('dragging Brightness to the right end sends brightness 1', (
    tester,
  ) async {
    await pump(tester);
    await tester.drag(find.byType(LumeSlider).first, const Offset(400, 0));
    await tester.pump();
    expect(read().colors.brightness, 100);
    expect(find.text('100'), findsNWidgets(2));
    expect(
      calls().last,
      'command([[vf-command, lumecolors, brightness, 1, eq]])',
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(calls().last, contains('eq=brightness=1:'));
  });

  testWidgets('each slider has its own reset', (tester) async {
    await pump(tester);
    await controller().setColors(const VideoColors(contrast: 150, hue: 90));
    await tester.pump();
    expect(find.byIcon(LucideIcons.rotateCcw), findsNWidgets(2));
    await tester.tap(find.byTooltip('Reset to 0°'));
    await tester.pump();
    expect(read().colors, const VideoColors(contrast: 150));
    expect(find.byIcon(LucideIcons.rotateCcw), findsOneWidget);
    expect(find.text('150%'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('Reset all puts every color back and removes the filter', (
    tester,
  ) async {
    await pump(tester);
    await controller().setColors(
      const VideoColors(brightness: -30, saturation: 40, hue: -60),
    );
    await tester.pump();
    expect(resetAll(tester).onPressed, isNotNull);
    engine.clearCalls();
    await tester.tap(find.text('Reset all'));
    await tester.pump();
    expect(read().colors.isDefault, isTrue);
    expect(calls(), ['setProperty([vf, ])']);
    expect(resetAll(tester).onPressed, isNull);
  });

  testWidgets('dragging Hue to the left end gives -180°', (tester) async {
    await pump(tester);
    await tester.drag(find.byType(LumeSlider).last, const Offset(-400, 0));
    await tester.pump();
    expect(read().colors.hue, -180);
    expect(calls().last, 'command([[vf-command, lumecolors, h, -180, hue]])');
    await tester.pump(const Duration(milliseconds: 200));
  });
}
