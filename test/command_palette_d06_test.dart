import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/command_palette/application/palette_search.dart';
import 'package:lume/features/command_palette/presentation/command_palette.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:lume/features/now_playing/application/right_panel.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

import 'support/music_seed.dart';

void main() {
  group('matching', () {
    test('every word must appear, in any order and case', () {
      expect(paletteMatches('night lines', 'Night Lines'), isTrue);
      expect(paletteMatches('LINES night', 'Night Lines'), isTrue);
      expect(paletteMatches('night day', 'Night Lines'), isFalse);
      expect(paletteMatches('  ', 'Night Lines'), isFalse);
    });

    test('a start of the text ranks before a word, then anywhere', () {
      expect(paletteRank('alb', 'Albums'), 0);
      expect(paletteRank('alb', 'Add album'), 1);
      expect(paletteRank('bum', 'Albums'), 2);
    });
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
      await tester.runAsync(() => seedLibrary(db));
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

    Future<void> press(
      WidgetTester tester,
      LogicalKeyboardKey key, {
      bool shift = false,
    }) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(key);
      if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(tester);
    }

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byKey(const Key('palette-box')), text);
      await tester.pump(const Duration(milliseconds: 150));
      await settle(tester);
    }

    Finder inPalette(String text) => find.descendant(
      of: find.byType(CommandPalette),
      matching: find.text(text),
    );

    String location() => router.state.uri.toString();

    testWidgets('Ctrl+K opens it on pages and actions, Esc closes it', (
      tester,
    ) async {
      await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.keyK);
      expect(find.byType(CommandPalette), findsOneWidget);
      expect(inPalette('PAGES'), findsOneWidget);
      expect(inPalette('Movies'), findsOneWidget);
      expect(inPalette('Albums'), findsOneWidget);
      // Actions follow the pages; a search brings them up.
      await type(tester, 'open');
      expect(inPalette('ACTIONS'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);
      expect(find.byType(CommandPalette), findsNothing);
      await close(tester);
    });

    testWidgets('the toolbar button and Ctrl+F open it too', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.byKey(const Key('palette-open')));
      await settle(tester);
      expect(find.byType(CommandPalette), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await settle(tester);

      await press(tester, LogicalKeyboardKey.keyF);
      expect(find.byType(CommandPalette), findsOneWidget);
      await close(tester);
    });

    testWidgets('typing groups songs, albums and artists from the library', (
      tester,
    ) async {
      await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.keyK);
      await type(tester, 'ada');
      expect(inPalette('SONGS'), findsOneWidget);
      expect(inPalette('ARTISTS'), findsOneWidget);
      expect(inPalette('Ada North'), findsWidgets);
      expect(inPalette('Amber'), findsOneWidget);
      await close(tester);
    });

    testWidgets('keys alone: type, move, Enter', (tester) async {
      final container = await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.keyK);
      await type(tester, 'artists');
      // The Artists page comes first; Down then Up comes back to it.
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await settle(tester);
      expect(find.byType(CommandPalette), findsNothing);
      expect(location(), '/music');
      expect(container.read(musicTabProvider), 2);
      await close(tester);
    });

    testWidgets('an album opens its page and the search is remembered', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.keyK);
      await type(tester, 'night');
      await tester.tap(inPalette('Night Lines'));
      await settle(tester);
      expect(location(), startsWith('/music/album/'));
      expect(container.read(recentSearchesProvider).value, ['night']);

      await press(tester, LogicalKeyboardKey.keyK);
      expect(inPalette('RECENT SEARCHES'), findsOneWidget);
      await tester.tap(inPalette('night'));
      await settle(tester);
      expect(inPalette('Night Lines'), findsOneWidget, reason: 'filled in');
      await close(tester);
    });

    testWidgets('finds single settings by their words (UX-13)', (tester) async {
      await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.keyK);
      await type(tester, 'subtitle size');
      expect(inPalette('Size'), findsOneWidget);
      expect(inPalette('Settings · Subtitles'), findsWidgets);
      await tester.tap(inPalette('Size'));
      await settle(tester);
      expect(location(), '/settings/subtitles');

      // A hint's words find the row too.
      await press(tester, LogicalKeyboardKey.keyK);
      await type(tester, 'flicker');
      expect(inPalette('Hardware decoding'), findsOneWidget);
      await close(tester);
    });

    testWidgets('shuffle, repeat, sleep timer and equalizer (UX-13)', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.keyK);
      await type(tester, 'shuffle');
      await tester.tap(inPalette('Turn shuffle on'));
      await settle(tester);
      expect(container.read(musicPlaybackProvider).shuffle, isTrue);

      await press(tester, LogicalKeyboardKey.keyK);
      await type(tester, 'shuffle');
      expect(inPalette('Turn shuffle off'), findsOneWidget);
      expect(inPalette('Turn shuffle on'), findsNothing);

      await type(tester, 'repeat');
      expect(inPalette('Repeat all songs'), findsOneWidget);
      expect(inPalette('Repeat this song'), findsOneWidget);
      expect(inPalette('Turn repeat off'), findsNothing, reason: 'off now');
      await tester.tap(inPalette('Repeat this song'));
      await settle(tester);
      expect(container.read(musicPlaybackProvider).repeat, QueueRepeat.one);

      await press(tester, LogicalKeyboardKey.keyK);
      await type(tester, 'sleep');
      expect(inPalette('Sleep timer: 30 min'), findsOneWidget);
      expect(
        inPalette('Sleep timer: end of this video or song'),
        findsOneWidget,
      );
      expect(inPalette('Turn off sleep timer'), findsNothing);

      await type(tester, 'equalizer');
      expect(inPalette('Open equalizer'), findsOneWidget);
      await close(tester);
    });

    testWidgets('says when nothing matches', (tester) async {
      await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.keyK);
      await type(tester, 'zzz');
      expect(inPalette('Nothing matches “zzz”'), findsOneWidget);
      await close(tester);
    });

    testWidgets('Ctrl+1–4, Ctrl+, and Ctrl+Shift+Q go to their pages', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      await press(tester, LogicalKeyboardKey.digit3);
      expect(location(), '/music');
      expect(container.read(musicTabProvider), 1);
      await press(tester, LogicalKeyboardKey.digit2);
      expect(container.read(musicTabProvider), 0);
      await press(tester, LogicalKeyboardKey.digit4);
      expect(container.read(musicTabProvider), 2);
      await press(tester, LogicalKeyboardKey.comma);
      expect(location(), '/settings');
      // 1280 wide has room for the right panel, so the queue opens there.
      await press(tester, LogicalKeyboardKey.keyQ, shift: true);
      expect(container.read(rightPanelProvider), NowPlayingTab.queue);
      await press(tester, LogicalKeyboardKey.digit1);
      expect(location(), '/home');
      await close(tester);
    });
  });
}

/// Searches and settings run on real I/O.
Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}
