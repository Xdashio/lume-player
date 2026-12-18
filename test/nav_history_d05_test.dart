import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/core/shell/nav_history.dart';
import 'package:lume/core/shell/nav_toolbar.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('NavHistory', () {
    late ProviderContainer container;
    late NavHistory history;

    setUp(() {
      container = ProviderContainer();
      history = container.read(navHistoryProvider.notifier);
    });
    tearDown(() => container.dispose());

    NavEntry at(String location, [int tab = 0]) =>
        (location: location, musicTab: tab);

    test('records pages and steps back and forward', () {
      history
        ..record(at('/home'))
        ..record(at('/music', 1))
        ..record(at('/music/album/3', 1));
      expect(history.canGoBack, isTrue);
      expect(history.canGoForward, isFalse);

      final shown = <NavEntry>[];
      expect(history.step(-1, shown.add), isTrue);
      expect(shown.single, at('/music', 1));
      expect(history.canGoForward, isTrue);
      expect(history.step(1, shown.add), isTrue);
      expect(shown.last, at('/music/album/3', 1));
      expect(history.step(1, shown.add), isFalse);
    });

    test('a new page after Back drops what was ahead', () async {
      history
        ..record(at('/home'))
        ..record(at('/music'))
        ..record(at('/settings'))
        ..step(-1, (_) {});
      await Future<void>.delayed(Duration.zero);
      history.record(at('/music', 2));
      expect(container.read(navHistoryProvider).entries, [
        at('/home'),
        at('/music'),
        at('/music', 2),
      ]);
      expect(history.canGoForward, isFalse);
    });

    test('the same page twice is one entry', () {
      history
        ..record(at('/home'))
        ..record(at('/home'));
      expect(container.read(navHistoryProvider).entries, hasLength(1));
    });

    test('keeps the newest 100', () {
      for (var i = 0; i < 130; i++) {
        history.record(at('/music/album/$i'));
      }
      final state = container.read(navHistoryProvider);
      expect(state.entries, hasLength(NavHistory.limit));
      expect(state.entries.first, at('/music/album/30'));
    });

    test('a step is not recorded as a new page while it lands', () async {
      history
        ..record(at('/home'))
        ..record(at('/music', 1))
        ..step(-1, (_) {})
        // The section changes before the route does.
        ..record(at('/music'))
        ..record(at('/home'));
      expect(history.canGoForward, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(container.read(navHistoryProvider).entries, hasLength(2));
    });
  });

  test('the section counts only on the Music page itself', () {
    expect(entryFor('/music', 2), (location: '/music', musicTab: 2));
    expect(entryFor('/home', 2), (location: '/home', musicTab: 0));
  });

  test('the player and the spike are never pages in the history', () {
    expect(isHistoryPage('/music/album/3'), isTrue);
    expect(isHistoryPage('/player'), isFalse);
    expect(isHistoryPage('/spike'), isFalse);
    expect(isHistoryPage(''), isFalse);
  });

  testWidgets("the player's Back returns to the page before it", (
    tester,
  ) async {
    Widget page(String name) => Scaffold(body: Text(name));
    final router = GoRouter(
      initialLocation: '/a',
      routes: [
        GoRoute(path: '/a', builder: (_, _) => page('a')),
        GoRoute(path: '/b', builder: (_, _) => page('b')),
        GoRoute(
          path: '/player',
          builder: (_, _) => Consumer(
            builder: (context, ref, _) => TextButton(
              onPressed: () => leaveToPreviousPage(ref, context),
              child: const Text('leave'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) =>
              NavHistoryScope(router: router, child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
    router.go('/b');
    await tester.pumpAndSettle();
    router.go('/player');
    await tester.pumpAndSettle();
    await tester.tap(find.text('leave'));
    await tester.pumpAndSettle();
    expect(find.text('b'), findsOneWidget);
  });

  group('in the app', () {
    late AppDatabase db;
    late GoRouter router;

    setUp(() => db = AppDatabase.forTesting());

    Future<ProviderContainer> pumpApp(WidgetTester tester) async {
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
      return ProviderScope.containerOf(tester.element(find.byType(AppShell)));
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    }

    bool enabled(WidgetTester tester, String key) =>
        tester
            .widget<IconButton>(
              find.descendant(
                of: find.byKey(Key(key)),
                matching: find.byType(IconButton),
              ),
            )
            .onPressed !=
        null;

    String location() => router.state.uri.toString();

    testWidgets('the toolbar steps back and forward, section included', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      expect(enabled(tester, 'nav-back'), isFalse);
      expect(enabled(tester, 'nav-forward'), isFalse);
      // UX-14: a disabled arrow is faint, not just a shade lighter.
      final arrow = tester.widget<IconButton>(
        find.descendant(
          of: find.byKey(const Key('nav-back')),
          matching: find.byType(IconButton),
        ),
      );
      expect(arrow.disabledColor!.a, closeTo(LumeOpacity.disabled, 0.01));

      await tester.tap(find.text('Artists'));
      await settle(tester);
      await tester.tap(find.text('Albums'));
      await settle(tester);
      expect(enabled(tester, 'nav-back'), isTrue);

      await tester.tap(find.byKey(const Key('nav-back')));
      await settle(tester);
      expect(container.read(musicTabProvider), 2, reason: 'Artists again');
      await tester.tap(find.byKey(const Key('nav-back')));
      await settle(tester);
      expect(location(), '/home');
      expect(enabled(tester, 'nav-back'), isFalse);
      expect(enabled(tester, 'nav-forward'), isTrue);

      await tester.tap(find.byKey(const Key('nav-forward')));
      await settle(tester);
      expect(location(), '/music');
      expect(container.read(musicTabProvider), 2);
      await close(tester);
    });

    testWidgets('Alt+arrows and the mouse side buttons step too', (
      tester,
    ) async {
      await pumpApp(tester);
      await tester.tap(find.text('Songs'));
      await settle(tester);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await settle(tester);
      expect(location(), '/home');

      final mouse = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kForwardMouseButton,
      );
      await mouse.down(tester.getCenter(find.byType(NavToolbar)));
      await mouse.up();
      await settle(tester);
      expect(location(), '/music');

      final back = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kBackMouseButton,
      );
      await back.down(tester.getCenter(find.byType(NavToolbar)));
      await back.up();
      await settle(tester);
      expect(location(), '/home');
      await close(tester);
    });

    testWidgets('a detail page shows its trail, which leads back up', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await tester.tap(find.text('Albums'));
      await settle(tester);
      // Cards push their page, as here.
      unawaited(router.push('/music/album/42'));
      await settle(tester);
      final trail = find.descendant(
        of: find.byType(NavToolbar),
        matching: find.text('Albums'),
      );
      expect(trail, findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget, reason: 'toolbar only');

      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await settle(tester);
      expect(location(), '/music', reason: 'Back from a pushed page');
      expect(container.read(musicTabProvider), 1);

      unawaited(router.push('/music/album/42'));
      await settle(tester);
      container.read(musicTabProvider.notifier).select(0);
      await tester.tap(trail);
      await settle(tester);
      expect(location(), '/music');
      expect(container.read(musicTabProvider), 1);

      router.go('/music/queue');
      await settle(tester);
      expect(
        find.descendant(
          of: find.byType(NavToolbar),
          matching: find.text('Queue'),
        ),
        findsOneWidget,
      );
      await close(tester);
    });
  });
}

/// Settings writes go to the database on real I/O.
Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}
