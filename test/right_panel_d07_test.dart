import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart' hide Playlist;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/mini_bar.dart';
import 'package:lume/features/now_playing/application/lyrics.dart';
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:lume/features/now_playing/application/right_panel.dart';
import 'package:lume/features/now_playing/presentation/lyrics_tab.dart';
import 'package:lume/features/now_playing/presentation/now_playing_view.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/lyrics_service.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState, Track;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

Track song(int id, String title) => Track(
  id: id,
  path: '/music/$title.mp3',
  folderId: 1,
  mtime: 1,
  title: title,
  artist: 'Ada North',
  albumArtist: 'Ada North',
  album: 'Night Lines',
  albumId: 1,
  artistId: 1,
  durationMs: 180000,
  hasEmbeddedLyrics: false,
  playCount: 0,
);

/// Keeps the queue in memory; nothing plays.
class StillMusic extends MusicPlaybackController {
  StillMusic(this.initial);

  final MusicPlayback initial;

  @override
  MusicPlayback build() => initial;

  @override
  Future<void> toggle() async {}
}

void main() {
  final songs = [song(1, 'Blue Hour'), song(2, 'Amber'), song(3, 'Coastline')];

  group('rightPanelFits', () {
    test('only from the panel width up', () {
      expect(rightPanelFits(LumeRightPanel.showFrom - 1), isFalse);
      expect(rightPanelFits(LumeRightPanel.showFrom), isTrue);
    });
  });

  group('in the shell', () {
    late FakeEngine engine;
    late AppDatabase db;
    late GoRouter router;

    setUp(() {
      final player = MockPlayer();
      when(player.dispose).thenAnswer((_) async {});
      engine = FakeEngine(player: player);
      db = AppDatabase.forTesting();
    });

    tearDown(() => engine.dispose());

    Future<ProviderContainer> pump(
      WidgetTester tester, {
      Size size = const Size(1400, 800),
    }) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      router = GoRouter(
        initialLocation: '/music',
        routes: [
          ShellRoute(
            builder: (context, state, child) =>
                AppShell(currentPath: state.uri.path, child: child),
            routes: [
              GoRoute(
                path: '/home',
                builder: (_, _) => const Scaffold(body: Text('Home page')),
              ),
              GoRoute(
                path: '/music',
                builder: (_, _) => const Scaffold(body: Text('Music page')),
                routes: [
                  GoRoute(
                    path: 'queue',
                    builder: (_, _) => const Scaffold(body: Text('Queue page')),
                  ),
                ],
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            playerEngineProvider.overrideWithValue(engine),
            musicPlaybackProvider.overrideWith(
              () => StillMusic(MusicPlayback(tracks: songs, index: 0)),
            ),
            lyricsLookupProvider.overrideWithValue(
              (track, {retry = false}) async => const LyricsResult(
                kind: LyricsKind.plain,
                source: LyricsSource.lrclib,
                plain: 'A quiet line',
              ),
            ),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            theme: lumeTheme(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(tester.element(find.byType(MiniBar)));
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    }

    final panel = find.byKey(const Key('right-panel'));

    testWidgets('the lyrics button opens the panel beside the page', (
      tester,
    ) async {
      final container = await pump(tester);
      expect(panel, findsNothing);

      await tester.tap(find.byTooltip('Lyrics (Ctrl+L)'));
      await tester.pumpAndSettle();
      expect(panel, findsOneWidget);
      expect(find.byType(NowPlayingView), findsNothing);
      expect(
        find.descendant(of: panel, matching: find.byType(LyricsTab)),
        findsOneWidget,
      );
      // The page stays in view beside it.
      expect(find.text('Music page'), findsOneWidget);
      expect(tester.getSize(panel).width, LumeRightPanel.width);

      await tester.tap(find.byTooltip('Close lyrics (Ctrl+L)'));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      expect(container.read(rightPanelProvider), isNull);
      await close(tester);
    });

    testWidgets('the queue button opens the Queue tab, not the page', (
      tester,
    ) async {
      final container = await pump(tester);
      await tester.tap(find.byTooltip('Queue'));
      await tester.pumpAndSettle();
      expect(container.read(rightPanelProvider), NowPlayingTab.queue);
      expect(router.state.uri.path, '/music');
      expect(
        find.descendant(of: panel, matching: find.text('Coastline')),
        findsOneWidget,
      );

      // The tabs switch in place.
      await tester.tap(find.byKey(const Key('right-panel-lyrics')));
      await tester.pumpAndSettle();
      expect(container.read(rightPanelProvider), NowPlayingTab.lyrics);

      await tester.tap(find.byKey(const Key('right-panel-close')));
      await tester.pumpAndSettle();
      expect(panel, findsNothing);
      await close(tester);
    });

    testWidgets('Ctrl+L toggles the panel on a wide window', (tester) async {
      final container = await pump(tester);
      Future<void> ctrlL() async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
      }

      await ctrlL();
      expect(container.read(rightPanelProvider), NowPlayingTab.lyrics);
      await ctrlL();
      expect(container.read(rightPanelProvider), isNull);
      await close(tester);
    });

    testWidgets('a narrow window keeps the overlay and the queue page', (
      tester,
    ) async {
      await pump(tester, size: const Size(1100, 720));
      await tester.tap(find.byTooltip('Lyrics (Ctrl+L)'));
      await tester.pumpAndSettle();
      expect(find.byType(NowPlayingView), findsOneWidget);
      expect(panel, findsNothing);
      await close(tester);
    });

    testWidgets('the panel hides when the window narrows, and comes back', (
      tester,
    ) async {
      final container = await pump(tester);
      container.read(rightPanelProvider.notifier).open(NowPlayingTab.queue);
      await tester.pumpAndSettle();
      expect(panel, findsOneWidget);

      tester.view.physicalSize = const Size(1100, 720);
      await tester.pumpAndSettle();
      expect(panel, findsNothing);

      tester.view.physicalSize = const Size(1400, 800);
      await tester.pumpAndSettle();
      expect(panel, findsOneWidget);
      await close(tester);
    });

    testWidgets('dragging the left edge resizes the panel and keeps it', (
      tester,
    ) async {
      final container = await pump(tester);
      container.read(rightPanelProvider.notifier).open(NowPlayingTab.queue);
      await tester.pumpAndSettle();

      await tester.drag(
        find.byKey(const Key('right-panel-resize')),
        const Offset(-60, 0),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).width, closeTo(400, 1));
      expect(
        container.read(appSettingsControllerProvider).value?.rightPanelWidth,
        closeTo(400, 1),
      );

      // Never past the widest.
      await tester.drag(
        find.byKey(const Key('right-panel-resize')),
        const Offset(-400, 0),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).width, LumeRightPanel.maxWidth);

      // Never under the narrowest, and the header still fits there.
      await tester.drag(
        find.byKey(const Key('right-panel-resize')),
        const Offset(400, 0),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(panel).width, LumeRightPanel.minWidth);
      expect(tester.takeException(), isNull);
      await close(tester);
    });
  });
}
