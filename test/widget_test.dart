import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/home/presentation/home_screen.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shell renders the sidebar and navigates between routes', (
    WidgetTester tester,
  ) async {
    final router = createRouter();
    addTearDown(router.dispose);

    // Override playerEngine with FakeEngine for testing
    final container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(FakeEngine()),
        // The real keychain does disk work that fake time never finishes.
        secureStoreProvider.overrideWithValue(MemorySecureStore()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: LumeApp(router: router),
      ),
    );

    // Home is the initial route; the 800 px test window shows the
    // sidebar collapsed to icons with tooltips (D-04).
    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byTooltip('Recent'), findsOneWidget);

    // Navigate via the sidebar.
    await tester.tap(find.byTooltip('Songs'));
    await tester.pumpAndSettle();
    expect(find.byType(MusicScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.byType(MusicScreen), findsNothing);

    // The player route renders without the rail.
    // Note: PlayerScreen requires a real media_kit Player which isn't available
    // in the test environment. Navigation to /player is tested in integration tests.
    // router.go('/player');
    // await tester.pumpAndSettle();
    // expect(find.byType(PlayerScreen), findsOneWidget);
    // expect(find.byType(AppShell), findsNothing);
  });

  for (final (name, brightness, palette) in [
    ('dark', Brightness.dark, LumePalette.dark),
    ('light', Brightness.light, LumePalette.light),
  ]) {
    testWidgets('the active sidebar item is bold with an amber edge bar '
        '($name system theme)', (WidgetTester tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      tester.view
        ..physicalSize = const Size(1280, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = createRouter();
      addTearDown(router.dispose);
      final db = AppDatabase.forTesting();

      // LumeApp reads providers (open files), so it needs a scope.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            playerEngineProvider.overrideWithValue(FakeEngine()),
            // The real keychain does disk work that fake time never
            // finishes.
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
          ],
          child: LumeApp(router: router),
        ),
      );
      await tester.pumpAndSettle();

      // Initial route is /home, so Recent is the active item.
      final bar = find.byKey(const Key('sidebar-edge-bar'));
      expect(bar, findsOneWidget);
      final decoration =
          tester.widget<Container>(bar).decoration! as BoxDecoration;
      expect(decoration.color, palette.accent);

      final recent = tester.widget<Text>(find.text('Recent'));
      expect(recent.style?.fontWeight, FontWeight.w700);
      expect(recent.style?.color, palette.textPrimary);
      final songs = tester.widget<Text>(find.text('Songs'));
      expect(songs.style?.fontWeight, FontWeight.w500);

      // Ctrl+B collapses it to icons; Recent keeps its tooltip.
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Recent'), findsNothing);
      expect(find.byTooltip('Recent'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    });
  }
}
