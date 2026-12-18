import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/lume_slider.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/data/db/database.dart' hide Playlist;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/mini_bar.dart';
import 'package:lume/features/now_playing/application/lyrics.dart';
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:lume/features/now_playing/presentation/lyrics_tab.dart';
import 'package:lume/features/now_playing/presentation/now_playing_panel.dart';
import 'package:lume/features/now_playing/presentation/now_playing_view.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/lyrics_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState, Track;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

Track song(int id, String title, {int seconds = 180}) => Track(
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
  durationMs: seconds * 1000,
  hasEmbeddedLyrics: false,
  playCount: 0,
);

/// Keeps the music in memory and records what the bar asks for.
class RecordingMusic extends MusicPlaybackController {
  RecordingMusic(this.initial);

  final MusicPlayback initial;
  final asked = <String>[];

  @override
  MusicPlayback build() => initial;

  @override
  Future<void> toggle() async => asked.add('toggle');

  @override
  Future<void> next() async => asked.add('next');

  @override
  Future<void> previous() async => asked.add('previous');

  @override
  Future<void> seek(Duration position) async =>
      asked.add('seek ${position.inSeconds}');

  @override
  Future<void> toggleShuffle({math.Random? random}) async =>
      asked.add('shuffle');

  @override
  Future<void> cycleRepeat() async => asked.add('repeat');
}

/// Adds songs to playlists in memory and records what it was asked.
class RecordingPlaylists extends PlaylistActions {
  final asked = <String>[];

  @override
  void build() {}

  @override
  Future<Result<List<int>, LumeError>> addTracks(
    int id,
    List<int> trackIds,
  ) async {
    asked.add('add $id $trackIds');
    return Result.success([for (final t in trackIds) t * 10]);
  }
}

void main() {
  final songs = [song(1, 'Blue Hour'), song(2, 'Amber'), song(3, 'Coastline')];
  late FakeEngine engine;

  setUp(() {
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
  });

  tearDown(() => engine.dispose());

  Future<RecordingMusic> pump(
    WidgetTester tester,
    MusicPlayback music, {
    List<Override> extra = const [],
  }) async {
    tester.view
      ..physicalSize = const Size(1280, 720)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final recording = RecordingMusic(music);
    final router = GoRouter(
      initialLocation: '/music',
      routes: [
        ShellRoute(
          builder: (context, state, child) =>
              AppShell(currentPath: state.uri.path, child: child),
          routes: [
            GoRoute(
              path: '/music',
              builder: (_, _) => const Scaffold(body: Text('Music page')),
            ),
            GoRoute(
              path: '/music/album/:id',
              builder: (_, state) =>
                  Scaffold(body: Text('Album ${state.pathParameters['id']}')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          playerEngineProvider.overrideWithValue(engine),
          musicPlaybackProvider.overrideWith(() => recording),
          // The Lyrics tab shows too; it finds nothing here.
          lyricsLookupProvider.overrideWithValue(
            (_, {retry = false}) async => const LyricsResult.none(),
          ),
          ...extra,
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
    return recording;
  }

  MusicPlayback waiting({bool shuffle = false, QueueRepeat? repeat}) =>
      MusicPlayback(
        tracks: songs,
        index: 0,
        resumeAt: const Duration(seconds: 30),
        shuffle: shuffle,
        repeat: repeat ?? QueueRepeat.off,
      );

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MiniBar)));

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Open Now Playing'));
    await tester.pumpAndSettle();
  }

  final view = find.byType(NowPlayingView);

  testWidgets('clicking the song in the mini bar opens Now Playing', (
    tester,
  ) async {
    await pump(tester, waiting());
    expect(view, findsNothing);

    await open(tester);
    expect(view, findsOneWidget);
    expect(
      find.descendant(of: view, matching: find.text('Blue Hour')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: view,
        matching: find.text('Ada North  ·  Night Lines'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: view, matching: find.text('0:30')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: view, matching: find.text('3:00')),
      findsOneWidget,
    );
    // It covers the whole window, the rail and the bar included.
    expect(tester.getSize(view), const Size(1280, 720));
  });

  testWidgets('Esc closes it', (tester) async {
    await pump(tester, waiting());
    await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(view, findsNothing);
    expect(container(tester).read(nowPlayingProvider), isFalse);
  });

  testWidgets('the close button closes it', (tester) async {
    await pump(tester, waiting());
    await open(tester);
    await tester.tap(find.byTooltip('Close (Esc)'));
    await tester.pumpAndSettle();
    expect(view, findsNothing);
  });

  testWidgets('the controls reach the music', (tester) async {
    final music = await pump(tester, waiting());
    await open(tester);
    Finder inView(String tooltip) =>
        find.descendant(of: view, matching: find.byTooltip(tooltip));
    await tester.tap(inView('Shuffle is off'));
    await tester.tap(inView('Previous (Ctrl+←)'));
    await tester.tap(inView('Play (Space)'));
    await tester.tap(inView('Next (Ctrl+→)'));
    await tester.tap(inView('Repeat is off'));
    await tester.pump();
    expect(music.asked, ['shuffle', 'previous', 'toggle', 'next', 'repeat']);
  });

  testWidgets('shuffle and repeat show when they are on', (tester) async {
    await pump(tester, waiting(shuffle: true, repeat: QueueRepeat.one));
    await open(tester);
    IconButton button(String tooltip) => tester.widget<IconButton>(
      find.descendant(
        of: view,
        matching: find.widgetWithIcon(
          IconButton,
          tooltip == 'shuffle' ? LumeIcons.shuffle : LumeIcons.repeat1,
        ),
      ),
    );
    expect(button('shuffle').isSelected, isTrue);
    expect(button('repeat').isSelected, isTrue);
    expect(find.byTooltip('Repeating this song'), findsOneWidget);
  });

  testWidgets('Space still plays and pauses while it is open', (tester) async {
    final music = await pump(tester, waiting());
    await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(music.asked, ['toggle']);
  });

  testWidgets('the volume icon mutes and unmutes', (tester) async {
    await pump(tester, waiting());
    await open(tester);
    await tester.tap(find.byTooltip('Mute'));
    await tester.pump();
    expect(container(tester).read(playerControllerProvider).muted, isTrue);
    expect(find.byTooltip('Unmute'), findsOneWidget);
  });

  testWidgets('it closes when the queue empties', (tester) async {
    final music = await pump(tester, waiting());
    await open(tester);
    music.state = const MusicPlayback();
    await tester.pumpAndSettle();
    expect(view, findsNothing);
  });

  final flight = find.byKey(const Key('cover-flight'));
  Rect coverIn(WidgetTester tester, Finder parent) => tester.getRect(
    find.descendant(of: parent, matching: find.byType(AlbumArt)).first,
  );

  testWidgets('the cover moves up from the mini bar over the slow time', (
    tester,
  ) async {
    await pump(tester, waiting());
    final mini = coverIn(tester, find.byType(MiniBar));
    await tester.tap(find.byTooltip('Open Now Playing'));
    await tester.pump();
    await tester.pump();
    expect(flight, findsOneWidget);
    expect(tester.getRect(flight), mini);
    await tester.pump(const Duration(milliseconds: 120));
    final midway = tester.getRect(flight);
    expect(midway.width, greaterThan(mini.width));
    expect(midway.top, lessThan(mini.top));
    await tester.pumpAndSettle();
    expect(flight, findsNothing);
    final big = coverIn(tester, view);
    expect(big.width, greaterThan(200));
    // Both real covers show again once it lands.
    for (final opacity in tester.widgetList<Opacity>(
      find.ancestor(of: find.byType(AlbumArt), matching: find.byType(Opacity)),
    )) {
      expect(opacity.opacity, 1);
    }
  });

  testWidgets('closing moves the cover back down to the mini bar', (
    tester,
  ) async {
    await pump(tester, waiting());
    final mini = coverIn(tester, find.byType(MiniBar));
    await open(tester);
    final big = coverIn(tester, view);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump();
    expect(tester.getRect(flight), big);
    await tester.pumpAndSettle();
    expect(flight, findsNothing);
    expect(view, findsNothing);
    expect(coverIn(tester, find.byType(MiniBar)), mini);
  });

  testWidgets('the song lines up on the cover edges; the stage beside it', (
    tester,
  ) async {
    await pump(tester, waiting());
    await open(tester);
    final cover = coverIn(tester, view);
    final title = tester.getRect(
      find.descendant(of: view, matching: find.text('Blue Hour')),
    );
    final slider = tester.getRect(
      find.descendant(of: view, matching: find.byType(LumeSlider)),
    );
    expect(title.left, cover.left);
    expect(slider.right, cover.right);
    final stage = tester.getRect(find.byType(NowPlayingPanel));
    expect(stage.left, greaterThan(cover.right + LumeSpacing.xxxl));
    expect(tester.takeException(), isNull);
  });

  testWidgets('with reduced motion it only fades, at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pump(tester, waiting());
    await tester.tap(find.byTooltip('Open Now Playing'));
    await tester.pump();
    await tester.pump();
    expect(tester.getTopLeft(view).dy, 0);
    expect(
      tester
          .widget<FadeTransition>(
            find
                .ancestor(of: view, matching: find.byType(FadeTransition))
                .first,
          )
          .opacity
          .value,
      1,
    );
  });

  testWidgets('the stage sits on the cover colours with no card', (
    tester,
  ) async {
    await pump(tester, waiting());
    await open(tester);
    final boxes = tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(NowPlayingPanel),
        matching: find.byType(DecoratedBox),
      ),
    );
    for (final box in boxes) {
      final decoration = box.decoration;
      if (decoration is BoxDecoration) {
        // The tab underline is the only border; nothing is a filled,
        // rounded card.
        expect(decoration.borderRadius, isNull);
        expect(decoration.color, isNull);
      }
    }
  });

  group('the song menu', () {
    testWidgets('Go to album closes Now Playing and opens the album', (
      tester,
    ) async {
      await pump(tester, waiting());
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('now-playing-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Go to album'));
      await tester.pumpAndSettle();
      expect(view, findsNothing);
      expect(find.text('Album 1'), findsOneWidget);
    });

    testWidgets('Add to playlist adds the song with Undo and Open', (
      tester,
    ) async {
      final playlists = RecordingPlaylists();
      final now = DateTime(2026, 12, 18);
      await pump(
        tester,
        waiting(),
        extra: [
          playlistActionsProvider.overrideWith(() => playlists),
          playlistListProvider.overrideWith(
            (ref) => Stream.value([
              PlaylistSummary(
                id: 4,
                name: 'Mix',
                createdAt: now,
                updatedAt: now,
                trackCount: 2,
                durationMs: 360000,
              ),
            ]),
          ),
        ],
      );
      await open(tester);
      await tester.tap(find.byKey(const ValueKey('now-playing-more')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add to playlist'));
      await tester.pumpAndSettle();
      expect(find.text('New playlist…'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('now-playing-playlist-4')));
      await tester.pumpAndSettle();
      expect(playlists.asked, ['add 4 [1]']);
      expect(find.text('Added Blue Hour to Mix'), findsOneWidget);
      expect(find.text('Undo'), findsOneWidget);
      expect(find.text('Open playlist'), findsOneWidget);
    });
  });

  testWidgets('on a wide screen the stage keeps to a reading width', (
    tester,
  ) async {
    await pump(tester, waiting());
    tester.view.physicalSize = const Size(2560, 1080);
    await tester.pumpAndSettle();
    await open(tester);
    final panel = find.byType(NowPlayingPanel);
    final tabs = tester.getRect(
      find.descendant(of: panel, matching: find.byType(LyricsTab)),
    );
    expect(tester.getSize(panel).width, greaterThan(LumeNowPlaying.stageMax));
    expect(tabs.width, lessThanOrEqualTo(LumeNowPlaying.stageMax));
    expect(tabs.left, tester.getRect(panel).left);
  });
}
