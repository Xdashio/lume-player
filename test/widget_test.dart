import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/home/presentation/home_screen.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shell renders the rail and navigates between routes', (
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

    // Home is the initial route and the rail is visible.
    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Home'), findsWidgets);

    // Navigate via the rail.
    await tester.tap(find.text('Music'));
    await tester.pumpAndSettle();
    expect(find.byType(MusicScreen), findsOneWidget);
    expect(find.byType(HomeScreen), findsNothing);

    await tester.tap(find.text('Settings'));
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
    testWidgets(
      'active rail item uses accentMuted background and accent icon/label '
      '($name system theme)',
      (WidgetTester tester) async {
        tester.platformDispatcher.platformBrightnessTestValue = brightness;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        final router = createRouter();
        addTearDown(router.dispose);

        // LumeApp reads providers (open files), so it needs a scope.
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              playerEngineProvider.overrideWithValue(FakeEngine()),
              // The real keychain does disk work that fake time never
              // finishes.
              secureStoreProvider.overrideWithValue(MemorySecureStore()),
            ],
            child: LumeApp(router: router),
          ),
        );

        // Initial route is /home, so the Home rail item is selected.
        final homeText = find.text('Home').first;
        expect(homeText, findsOneWidget);
        final homeContainer = find.ancestor(
          of: homeText,
          matching: find.byType(AnimatedContainer),
        );
        expect(homeContainer, findsOneWidget);

        final container = tester.widget<AnimatedContainer>(homeContainer);
        final decoration = container.decoration as BoxDecoration?;
        expect(decoration, isNotNull);
        expect(decoration!.color, equals(palette.accentMuted));

        final icon = tester.widget<Icon>(
          find.descendant(of: homeContainer, matching: find.byType(Icon)).first,
        );
        expect(icon.color, equals(palette.accent));

        final text = tester.widget<Text>(
          find.descendant(of: homeContainer, matching: find.byType(Text)).first,
        );
        expect(text.style?.color, equals(palette.accentHover));
      },
    );
  }
}
