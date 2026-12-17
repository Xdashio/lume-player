import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/app.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart' hide Playlist;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/mini_bar.dart';
import 'package:lume/features/now_playing/application/lyrics.dart';
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:lume/features/now_playing/presentation/now_playing_panel.dart';
import 'package:lume/features/now_playing/presentation/now_playing_view.dart';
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

void main() {
  final songs = [song(1, 'Blue Hour'), song(2, 'Amber'), song(3, 'Coastline')];
  late FakeEngine engine;

  setUp(() {
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
  });

  tearDown(() => engine.dispose());

  Future<RecordingMusic> pump(WidgetTester tester, MusicPlayback music) async {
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
      find.descendant(of: view, matching: find.text('Ada North')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: view, matching: find.text('Night Lines')),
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
          tooltip == 'shuffle' ? LucideIcons.shuffle : LucideIcons.repeat1,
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

  testWidgets('it rises in over the slow motion time', (tester) async {
    await pump(tester, waiting());
    await tester.tap(find.byTooltip('Open Now Playing'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 160));
    final halfway = tester.getTopLeft(view).dy;
    expect(halfway, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getTopLeft(view).dy, 0);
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

  test('the panel fill is the panel colour at 60%, not a fixed colour', () {
    final fill = NowPlayingPanel.fillFrom(LumeColors.panel);
    expect(fill.toARGB32(), 0x9916171F);
    // A light panel colour gives a light glass, so light mode reads.
    final light = NowPlayingPanel.fillFrom(const Color(0xFFFFFFFF));
    expect(light.toARGB32(), 0x99FFFFFF);
  });
}
