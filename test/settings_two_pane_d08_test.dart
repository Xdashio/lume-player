import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('a section comes from its address, General for anything else', () {
    expect(SettingsPage.from('playback'), SettingsPage.playback);
    expect(SettingsPage.from('nope'), SettingsPage.playback);
    expect(SettingsPage.from(null), SettingsPage.playback);
    // UX-11: the old sections lead to where their settings went.
    expect(SettingsPage.from('general'), SettingsPage.playback);
    expect(SettingsPage.from('music'), SettingsPage.audio);
    expect(SettingsPage.from('about'), SettingsPage.appearance);
    expect(SettingsPage.audio.path, '/settings/audio');
  });

  group('in the app', () {
    late AppDatabase db;
    late GoRouter router;

    setUp(() => db = AppDatabase.forTesting());

    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }

    Future<void> pumpApp(WidgetTester tester, String at) async {
      tester.view
        ..physicalSize = const Size(1280, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      router = createRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            playerEngineProvider.overrideWithValue(FakeEngine()),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
          ],
          child: LumeApp(router: router),
        ),
      );
      await settle(tester);
      router.go(at);
      await settle(tester);
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    }

    Finder title(String text) => find.descendant(
      of: find.byType(SettingsSection),
      matching: find.text(text),
    );

    testWidgets('Settings opens on Playback, beside the section list', (
      tester,
    ) async {
      await pumpApp(tester, '/settings');
      expect(title('Playback'), findsOneWidget);
      // UX-11: six sections, not nine.
      expect(SettingsPage.values, hasLength(6));
      for (final page in SettingsPage.values) {
        expect(
          find.byKey(Key('settings-section-${page.name}')),
          findsOneWidget,
        );
      }
      // The section sits right of the list, no wider than its cap.
      final list = tester.getRect(
        find.byKey(const Key('settings-section-playback')),
      );
      final section = tester.getRect(find.byType(SettingsSection));
      expect(section.left, greaterThan(list.right));
      expect(section.width, lessThanOrEqualTo(LumeSettings.contentMaxWidth));
      await close(tester);
    });

    testWidgets('a section opens at its own address, Back returns', (
      tester,
    ) async {
      await pumpApp(tester, '/settings');
      await tester.tap(find.byKey(const Key('settings-section-subtitles')));
      await settle(tester);
      expect(router.state.uri.path, '/settings/subtitles');
      expect(title('Subtitles'), findsOneWidget);
      // The toolbar trail names where it is.
      expect(find.text('Settings'), findsWidgets);

      await tester.tap(find.byKey(const Key('settings-section-appearance')));
      await settle(tester);
      expect(router.state.uri.path, '/settings/appearance');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await settle(tester);
      expect(router.state.uri.path, '/settings/subtitles');
      await close(tester);
    });

    testWidgets('a deep link opens its section', (tester) async {
      await pumpApp(tester, '/settings/appearance');
      expect(title('Appearance & about'), findsOneWidget);
      expect(find.byKey(const ValueKey('theme-mode')), findsOneWidget);
      await close(tester);
    });

    testWidgets('the palette opens a section by name', (tester) async {
      await pumpApp(tester, '/home');
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(tester);
      await tester.enterText(find.byKey(const Key('palette-box')), 'subtit');
      await tester.pump(const Duration(milliseconds: 150));
      await settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(router.state.uri.path, '/settings/subtitles');
      await close(tester);
    });
  });
}
