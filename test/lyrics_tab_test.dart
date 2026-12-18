import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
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
import 'package:lume/features/now_playing/presentation/lyrics_tab.dart';
import 'package:lume/features/now_playing/presentation/now_playing_panel.dart';
import 'package:lume/features/now_playing/presentation/now_playing_view.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/lyrics_service.dart';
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

/// Keeps the music in memory and records what the view asks for.
class RecordingMusic extends MusicPlaybackController {
  RecordingMusic(this.initial);

  final MusicPlayback initial;
  final asked = <String>[];

  @override
  MusicPlayback build() => initial;

  /// Moves the song to [at], as the player would while it plays.
  // ignore: use_setters_to_change_properties
  void at(Duration at) => state = state.copyWith(resumeAt: () => at);

  @override
  Future<void> toggle() async => asked.add('toggle');

  @override
  Future<void> seek(Duration position) async =>
      asked.add('seek ${position.inMilliseconds}');

  @override
  Future<void> remove(int index) async => asked.add('remove $index');

  @override
  Future<void> clear() async => asked.add('clear');

  @override
  Future<void> playAt(int index) async => asked.add('play $index');

  @override
  Future<void> toggleShuffle({math.Random? random}) async =>
      asked.add('shuffle');
}

/// LRCLIB-style answers for the lookups, and what was asked.
class FakeLookup {
  FakeLookup(this.answer);

  LyricsResult Function(Track track, bool retry) answer;
  final asked = <String>[];

  Future<LyricsResult> call(Track track, {bool retry = false}) async {
    asked.add('${track.title}${retry ? ' retry' : ''}');
    return answer(track, retry);
  }
}

/// Synced lines four seconds apart: "Line 0" at 0:00, "Line 1" at 0:04…
LyricsResult synced(int count) => LyricsResult(
  kind: LyricsKind.synced,
  source: LyricsSource.lrclib,
  lines: [
    for (var i = 0; i < count; i++)
      (time: Duration(seconds: 4 * i), text: 'Line $i'),
  ],
);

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
    FakeLookup lookup, {
    Duration at = Duration.zero,
    Size size = const Size(1280, 720),
    bool open = true,
    List<Override> extra = const [],
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final recording = RecordingMusic(
      MusicPlayback(tracks: songs, index: 0, resumeAt: at),
    );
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
          lyricsLookupProvider.overrideWithValue(lookup.call),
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
    if (open) {
      await tester.tap(find.byTooltip('Open Now Playing'));
      await tester.pumpAndSettle();
    }
    return recording;
  }

  ProviderContainer container(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(MiniBar)));

  Color? colorOf(WidgetTester tester, String text) => tester
      .widget<AnimatedDefaultTextStyle>(
        find
            .ancestor(
              of: find.text(text),
              matching: find.byType(AnimatedDefaultTextStyle),
            )
            .first,
      )
      .style
      .color;

  double scaleOf(WidgetTester tester, String text) => tester
      .widget<AnimatedScale>(
        find.ancestor(
          of: find.text(text),
          matching: find.byType(AnimatedScale),
        ),
      )
      .scale;

  ScrollPosition lyricsScroll(WidgetTester tester) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byType(SyncedLyrics),
          matching: find.byType(Scrollable),
        ),
      )
      .position;

  group('synced lyrics', () {
    testWidgets('the line being sung is bright and larger', (tester) async {
      final music = await pump(
        tester,
        FakeLookup((_, _) => synced(6)),
        at: const Duration(seconds: 9),
      );
      // 0:09 is in "Line 2" (0:08 to 0:12).
      expect(colorOf(tester, 'Line 2'), LumeColors.textPrimary);
      expect(scaleOf(tester, 'Line 2'), 1.05);
      expect(colorOf(tester, 'Line 1'), LumeColors.textTertiary);
      expect(scaleOf(tester, 'Line 1'), 1);
      expect(find.text('Lyrics from LRCLIB'), findsOneWidget);

      music.at(const Duration(seconds: 13));
      await tester.pumpAndSettle();
      expect(colorOf(tester, 'Line 3'), LumeColors.textPrimary);
      expect(colorOf(tester, 'Line 2'), LumeColors.textTertiary);
    });

    testWidgets('on the stage the lines are large and the sung one bolder', (
      tester,
    ) async {
      await pump(
        tester,
        FakeLookup((_, _) => synced(6)),
        at: const Duration(seconds: 9),
      );
      TextStyle styleOf(String text) => tester
          .widget<AnimatedDefaultTextStyle>(
            find
                .ancestor(
                  of: find.text(text),
                  matching: find.byType(AnimatedDefaultTextStyle),
                )
                .first,
          )
          .style;
      expect(styleOf('Line 1').fontSize, LumeType.lyric.fontSize);
      expect(styleOf('Line 2').fontWeight, FontWeight.w800);
      expect(styleOf('Line 1').fontWeight, FontWeight.w700);
      // The lines start level with the tab names over them.
      final tab = tester.getRect(find.text('Lyrics'));
      expect(tester.getRect(find.text('Line 1')).left, tab.left);
    });

    testWidgets('clicking a line plays the song from there', (tester) async {
      final music = await pump(tester, FakeLookup((_, _) => synced(6)));
      await tester.tap(find.text('Line 4'));
      expect(music.asked, ['seek 16000']);
    });

    testWidgets('a line without words shows a note', (tester) async {
      await pump(
        tester,
        FakeLookup(
          (_, _) => const LyricsResult(
            kind: LyricsKind.synced,
            source: LyricsSource.lrcFile,
            lines: [
              (time: Duration.zero, text: 'Hello'),
              (time: Duration(seconds: 3), text: ''),
            ],
          ),
        ),
      );
      expect(find.text('♪'), findsOneWidget);
      expect(find.text('Lyrics from a .lrc file'), findsOneWidget);
    });

    testWidgets('the list follows the song', (tester) async {
      final music = await pump(tester, FakeLookup((_, _) => synced(60)));
      final scroll = lyricsScroll(tester);
      // The first line already sits at the reading spot.
      expect(scroll.pixels, lessThan(30));
      final start = scroll.pixels;

      music.at(const Duration(seconds: 4 * 40));
      await tester.pumpAndSettle();
      // Line 40 sits a bit above the middle of the list.
      final list = tester.getRect(find.byType(SyncedLyrics));
      final line = tester.getRect(find.text('Line 40'));
      final spot = list.top + list.height * SyncedLyrics.lineAlignment;
      expect(scroll.pixels, greaterThan(start));
      expect((line.top - spot).abs(), lessThan(24));
    });

    testWidgets('it waits 4 seconds after the user scrolls', (tester) async {
      final music = await pump(tester, FakeLookup((_, _) => synced(60)));
      final scroll = lyricsScroll(tester);

      // The user scrolls down to read ahead.
      await tester.drag(find.text('Line 3'), const Offset(0, -300));
      await tester.pumpAndSettle();
      final read = scroll.pixels;
      expect(read, greaterThan(0));

      // The song moves on, but the list stays where the user put it.
      music.at(const Duration(seconds: 4 * 20));
      await tester.pumpAndSettle();
      expect(scroll.pixels, read);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(scroll.pixels, read);

      // Four seconds after the scroll it catches up with the song.
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(scroll.pixels, isNot(read));
      final list = tester.getRect(find.byType(SyncedLyrics));
      final line = tester.getRect(find.text('Line 20'));
      final spot = list.top + list.height * SyncedLyrics.lineAlignment;
      expect((line.top - spot).abs(), lessThan(24));
    });
  });

  testWidgets('plain lyrics show as text', (tester) async {
    await pump(
      tester,
      FakeLookup(
        (_, _) => const LyricsResult(
          kind: LyricsKind.plain,
          source: LyricsSource.embedded,
          plain: 'First words\nSecond words',
        ),
      ),
    );
    expect(find.text('First words\nSecond words'), findsOneWidget);
    expect(find.text("Lyrics from the song's tags"), findsOneWidget);
  });

  testWidgets('an instrumental says so', (tester) async {
    await pump(
      tester,
      FakeLookup(
        (_, _) => const LyricsResult(
          kind: LyricsKind.instrumental,
          source: LyricsSource.lrclib,
        ),
      ),
    );
    expect(find.text('Instrumental'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('no lyrics: Retry asks every source again', (tester) async {
    final lookup = FakeLookup(
      (_, retry) => retry ? synced(3) : const LyricsResult.none(),
    );
    await pump(tester, lookup);
    expect(find.text('No lyrics found'), findsOneWidget);
    expect(
      find.text(
        "Lume looked in the song's tags, for a .lrc file beside it, and on "
        'LRCLIB.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(lookup.asked, ['Blue Hour', 'Blue Hour retry']);
    expect(find.text('Line 0'), findsOneWidget);
  });

  testWidgets('offline, it says the lyrics service could not be reached', (
    tester,
  ) async {
    await pump(
      tester,
      FakeLookup((_, _) => const LyricsResult.none(offline: true)),
    );
    expect(find.text("Couldn't reach the lyrics service"), findsOneWidget);
    expect(
      find.text('Check your connection and try again, or add a lyrics file.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Add lyrics file'), findsOneWidget);
  });

  group('Add lyrics file', () {
    final none = FakeLookup((_, _) => const LyricsResult.none(offline: true));

    testWidgets('a picked file shows its words', (tester) async {
      final imported = <String>[];
      await pump(
        tester,
        none,
        extra: [
          lyricsFilePickerProvider.overrideWithValue(
            ({required label}) async => '/music/Blue Hour.lrc',
          ),
          lyricsImportProvider.overrideWithValue((track, path) async {
            imported.add('${track.title} $path');
            return synced(3);
          }),
        ],
      );
      await tester.tap(find.text('Add lyrics file'));
      await tester.pumpAndSettle();
      expect(imported, ['Blue Hour /music/Blue Hour.lrc']);
      expect(find.text('Line 0'), findsOneWidget);
      expect(find.text('Add lyrics file'), findsNothing);
    });

    testWidgets('a file it cannot read says so and changes nothing', (
      tester,
    ) async {
      await pump(
        tester,
        none,
        extra: [
          lyricsFilePickerProvider.overrideWithValue(
            ({required label}) async => '/music/empty.txt',
          ),
          lyricsImportProvider.overrideWithValue((_, _) async => null),
        ],
      );
      await tester.tap(find.text('Add lyrics file'));
      await tester.pumpAndSettle();
      expect(find.text("Couldn't read that lyrics file"), findsOneWidget);
      expect(find.text("Couldn't reach the lyrics service"), findsOneWidget);
    });

    testWidgets('cancelling the picker changes nothing', (tester) async {
      var imports = 0;
      await pump(
        tester,
        none,
        extra: [
          lyricsFilePickerProvider.overrideWithValue(
            ({required label}) async => null,
          ),
          lyricsImportProvider.overrideWithValue((_, _) async {
            imports++;
            return synced(3);
          }),
        ],
      );
      await tester.tap(find.text('Add lyrics file'));
      await tester.pumpAndSettle();
      expect(imports, 0);
      expect(find.text("Couldn't read that lyrics file"), findsNothing);
    });
  });

  testWidgets('the scrollbar shows only under the pointer', (tester) async {
    await pump(tester, FakeLookup((_, _) => synced(60)));
    final lyrics = find.byType(SyncedLyrics);
    expect(
      find.descendant(of: lyrics, matching: find.byType(Scrollbar)),
      findsNothing,
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: tester.getCenter(lyrics));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: lyrics, matching: find.byType(Scrollbar)),
      findsOneWidget,
    );
  });

  testWidgets('a new song brings its own lyrics', (tester) async {
    final lookup = FakeLookup(
      (track, _) => LyricsResult(
        kind: LyricsKind.synced,
        source: LyricsSource.lrclib,
        lines: [(time: Duration.zero, text: '${track.title} words')],
      ),
    );
    final music = await pump(tester, lookup);
    expect(find.text('Blue Hour words'), findsOneWidget);

    music.state = music.state.copyWith(index: 1);
    await tester.pumpAndSettle();
    expect(find.text('Amber words'), findsOneWidget);
    expect(lookup.asked, ['Blue Hour', 'Amber']);
  });

  group('Ctrl+L', () {
    testWidgets('opens Now Playing on Lyrics, and closes it again', (
      tester,
    ) async {
      // Narrower than the right panel needs, so Ctrl+L uses the overlay.
      await pump(
        tester,
        FakeLookup((_, _) => synced(3)),
        open: false,
        size: const Size(1100, 720),
      );
      container(tester)
          .read(nowPlayingTabProvider.notifier)
          .select(NowPlayingTab.queue);
      expect(find.byType(NowPlayingView), findsNothing);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(NowPlayingView), findsOneWidget);
      expect(find.byType(LyricsTab), findsOneWidget);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(NowPlayingView), findsNothing);
    });

    testWidgets('from the Queue tab it switches to Lyrics', (tester) async {
      await pump(tester, FakeLookup((_, _) => synced(3)));
      await tester.tap(find.text('Queue'));
      await tester.pumpAndSettle();
      expect(find.byType(LyricsTab), findsNothing);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      expect(find.byType(NowPlayingView), findsOneWidget);
      expect(find.byType(LyricsTab), findsOneWidget);
    });
  });

  testWidgets('the mini bar lyrics button opens the lyrics', (tester) async {
    await pump(tester, FakeLookup((_, _) => synced(3)), open: false);
    await tester.tap(find.byTooltip('Lyrics (Ctrl+L)'));
    await tester.pumpAndSettle();
    expect(find.byType(LyricsTab), findsOneWidget);
    expect(find.text('Line 0'), findsOneWidget);
  });

  group('Queue tab', () {
    Finder inPanel(Finder f) =>
        find.descendant(of: find.byType(NowPlayingPanel), matching: f);

    testWidgets('shows the song playing now and up next', (tester) async {
      await pump(tester, FakeLookup((_, _) => synced(3)));
      await tester.tap(find.text('Queue'));
      await tester.pumpAndSettle();
      expect(inPanel(find.text('Playing')), findsOneWidget);
      expect(inPanel(find.text('Up next')), findsOneWidget);
      expect(inPanel(find.text('Amber')), findsOneWidget);
      expect(inPanel(find.text('Coastline')), findsOneWidget);
    });

    testWidgets('remove, play and clear reach the queue', (tester) async {
      final music = await pump(tester, FakeLookup((_, _) => synced(3)));
      await tester.tap(find.text('Queue'));
      await tester.pumpAndSettle();

      await tester.tap(inPanel(find.text('Coastline')));
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(gesture.removePointer);
      await gesture.moveTo(tester.getCenter(inPanel(find.text('Amber'))));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove from queue'));
      await tester.tap(inPanel(find.text('Clear')));
      expect(music.asked, ['play 2', 'remove 1', 'clear']);
    });
  });

  testWidgets('in a narrow window the tabs sit under the song', (tester) async {
    await pump(
      tester,
      FakeLookup((_, _) => synced(3)),
      // Narrower than the split; the mini bar under it needs 834.
      size: const Size(860, 720),
    );
    final panel = tester.getRect(find.byType(NowPlayingPanel));
    final title = tester.getRect(
      find.descendant(
        of: find.byType(NowPlayingView),
        matching: find.text('Blue Hour'),
      ),
    );
    expect(panel.top, greaterThan(title.bottom));
    expect(tester.takeException(), isNull);
  });
}
