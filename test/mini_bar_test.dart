import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/database.dart' hide Playlist;
import 'package:lume/features/equalizer/presentation/equalizer_dialog.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/mini_bar.dart';
import 'package:lume/features/video_player/presentation/widgets/seek_bar.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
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

  @override
  Future<void> close() async {
    asked.add('close');
    state = const MusicPlayback();
  }

  @override
  Future<void> undoClose() async {
    asked.add('undo');
    state = initial;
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

  Future<(RecordingMusic, GoRouter)> pump(
    WidgetTester tester,
    MusicPlayback music, {
    String at = '/home',
    Size size = const Size(1280, 720),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final recording = RecordingMusic(music);
    final router = GoRouter(
      initialLocation: at,
      routes: [
        ShellRoute(
          builder: (context, state, child) =>
              AppShell(currentPath: state.uri.path, child: child),
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => const Scaffold(
                body: Center(child: SizedBox(width: 200, child: TextField())),
              ),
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
            GoRoute(
              path: '/settings',
              builder: (_, _) => const Scaffold(body: Text('Settings')),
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
    engine.clearCalls();
    return (recording, router);
  }

  MusicPlayback waiting({
    int index = 0,
    QueueRepeat repeat = QueueRepeat.off,
  }) => MusicPlayback(
    tracks: songs,
    index: index,
    resumeAt: const Duration(seconds: 30),
    repeat: repeat,
  );

  testWidgets('with nothing in the queue there is no bar', (tester) async {
    await pump(tester, const MusicPlayback());
    expect(find.byType(SeekBar), findsNothing);
    expect(find.byTooltip('Queue'), findsNothing);
  });

  testWidgets('shows the song, where it waits and its length', (tester) async {
    await pump(tester, waiting());
    expect(tester.getSize(find.byType(MiniBar)).height, 72);
    expect(find.text('Blue Hour'), findsOneWidget);
    expect(find.text('Ada North'), findsOneWidget);
    expect(find.text('0:30'), findsOneWidget);
    expect(find.text('3:00'), findsOneWidget);
    expect(find.byTooltip('Play (Space)'), findsOneWidget);
    // Lyrics open Now Playing on its Lyrics tab.
    final lyrics = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, LumeIcons.lyrics),
    );
    expect(lyrics.onPressed, isNotNull);
    expect(find.byTooltip('Lyrics (Ctrl+L)'), findsOneWidget);
  });

  testWidgets('a queue hidden at launch shows no bar', (tester) async {
    await pump(tester, MusicPlayback(tracks: songs, index: 0, hidden: true));
    expect(find.byType(SeekBar), findsNothing);
    expect(find.text('Blue Hour'), findsNothing);
  });

  testWidgets('close shows only while paused', (tester) async {
    await pump(
      tester,
      MusicPlayback(tracks: songs, index: 0, loaded: true, playing: true),
    );
    expect(find.byTooltip('Close'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await pump(tester, waiting());
    expect(find.byTooltip('Close'), findsOneWidget);
  });

  testWidgets('close takes the music away, and Undo brings it back', (
    tester,
  ) async {
    final (music, _) = await pump(tester, waiting());

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(music.asked, ['close']);
    expect(find.text('Blue Hour'), findsNothing);
    expect(find.text('Music closed'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(music.asked, ['close', 'undo']);
    expect(find.text('Blue Hour'), findsOneWidget);
  });

  testWidgets('previous, play and next reach the music', (tester) async {
    final (music, _) = await pump(tester, waiting());
    await tester.tap(find.byTooltip('Previous (Ctrl+←)'));
    await tester.tap(find.byTooltip('Play (Space)'));
    await tester.tap(find.byTooltip('Next (Ctrl+→)'));
    await tester.pump();
    expect(music.asked, ['previous', 'toggle', 'next']);
  });

  testWidgets('Next is off on the last song unless repeating the queue', (
    tester,
  ) async {
    await pump(tester, waiting(index: 2));
    IconButton nextButton() => tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, LumeIcons.skipForward),
    );
    expect(nextButton().onPressed, isNull);

    await tester.pumpWidget(const SizedBox());
    await pump(tester, waiting(index: 2, repeat: QueueRepeat.all));
    expect(nextButton().onPressed, isNotNull);
  });

  testWidgets('clicking the seek bar moves within the song', (tester) async {
    final (music, _) = await pump(tester, waiting());
    final bar = tester.getRect(find.byType(SeekBar));
    await tester.tapAt(Offset(bar.left + bar.width / 2, bar.center.dy));
    await tester.pump();
    expect(music.asked, ['seek 90']);
  });

  testWidgets('the queue button opens the queue and closes it again', (
    tester,
  ) async {
    // Narrower than the right panel needs, so the queue is a page.
    final (_, router) = await pump(
      tester,
      waiting(),
      at: '/music',
      size: const Size(1100, 720),
    );
    await tester.tap(find.byTooltip('Queue'));
    await tester.pumpAndSettle();
    expect(find.text('Queue page'), findsOneWidget);
    expect(find.byTooltip('Close queue'), findsOneWidget);

    await tester.tap(find.byTooltip('Close queue'));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, '/music');
    expect(find.text('Music page'), findsOneWidget);
  });

  testWidgets('the equalizer button opens the equalizer', (tester) async {
    await pump(tester, waiting(), at: '/music');
    await tester.tap(find.byTooltip('Equalizer (Ctrl+E)'));
    await tester.pumpAndSettle();
    expect(find.byType(EqualizerDialog), findsOneWidget);
  });

  testWidgets('the bar shows on Settings too', (tester) async {
    await pump(tester, waiting(), at: '/settings');
    expect(find.byType(SeekBar), findsOneWidget);
  });

  testWidgets('music keys work with nothing clicked', (tester) async {
    final (music, _) = await pump(tester, waiting(), at: '/settings');

    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    Future<void> ctrl(LogicalKeyboardKey key) async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(key);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    }

    await ctrl(LogicalKeyboardKey.arrowRight);
    await ctrl(LogicalKeyboardKey.arrowLeft);
    await ctrl(LogicalKeyboardKey.keyS);
    await ctrl(LogicalKeyboardKey.keyR);
    await ctrl(LogicalKeyboardKey.arrowDown);
    await tester.pump();

    expect(music.asked, ['toggle', 'next', 'previous', 'shuffle', 'repeat']);
    expect(
      engine.calls.map((c) => c.toString()),
      contains('setVolume([95.0])'),
    );
  });

  testWidgets('a space typed in a text box stays in the box', (tester) async {
    final (music, _) = await pump(tester, waiting());
    await tester.tap(find.byType(TextField));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'a');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(music.asked, isEmpty);
  });

  testWidgets('without music the keys do nothing', (tester) async {
    final (music, _) = await pump(tester, const MusicPlayback());
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pump();
    expect(music.asked, isEmpty);
  });

  test('while a song loads after a video, the bar keeps its place', () {
    const player = PlayerState(
      mode: PlaybackMode.music,
      duration: Duration(minutes: 3),
    );
    final loading = waiting().copyWith(loaded: true);
    expect(
      musicProgress(loading, player).position,
      const Duration(seconds: 30),
    );

    final back = loading.copyWith(resumeAt: () => null);
    final there = player.copyWith(position: const Duration(seconds: 31));
    expect(musicProgress(back, there).position, const Duration(seconds: 31));
  });

  for (final width in [1100.0, 900.0, 833.0, 700.0, 520.0, 360.0]) {
    testWidgets('fits a ${width.toInt()} px window without overflow', (
      tester,
    ) async {
      await pump(tester, waiting(), size: Size(width, 720));
      expect(tester.takeException(), isNull);
      expect(find.text('Blue Hour'), findsOneWidget);
      expect(find.byTooltip('Play (Space)'), findsOneWidget);
      // Hovering the volume opens its slider; that must fit too.
      final volume = find.byTooltip('Mute (M)');
      if (volume.evaluate().isNotEmpty) {
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: tester.getCenter(volume));
        addTearDown(mouse.removePointer);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('shuffle and repeat sit beside the transport and show when on', (
    tester,
  ) async {
    final (music, _) = await pump(tester, waiting());
    final shuffle = find.byTooltip('Shuffle is off (Ctrl+S)');
    expect(shuffle, findsOneWidget);
    expect(find.byTooltip('Repeat is off (Ctrl+R)'), findsOneWidget);
    await tester.tap(shuffle);
    await tester.tap(find.byTooltip('Repeat is off (Ctrl+R)'));
    await tester.pump();
    expect(music.asked, ['shuffle', 'repeat']);

    await tester.pumpWidget(const SizedBox());
    await pump(
      tester,
      waiting(repeat: QueueRepeat.one).copyWith(shuffle: true),
    );
    final on = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, LumeIcons.shuffle),
    );
    expect(on.isSelected, isTrue);
    expect(find.byTooltip('Shuffle is on (Ctrl+S)'), findsOneWidget);
    // Repeating one song shows the icon with the 1.
    expect(find.widgetWithIcon(IconButton, LumeIcons.repeat1), findsOneWidget);
    expect(find.byTooltip('Repeating this song (Ctrl+R)'), findsOneWidget);
  });

  testWidgets('a wide bar keeps the volume slider open', (tester) async {
    await pump(tester, waiting(), size: const Size(1366, 768));
    expect(find.bySemanticsLabel('Volume'), findsOneWidget);
    final slider = find.ancestor(
      of: find.bySemanticsLabel('Volume'),
      matching: find.byType(AnimatedContainer),
    );
    expect(tester.getSize(slider.first).width, greaterThan(0));

    await tester.pumpWidget(const SizedBox());
    await pump(tester, waiting(), size: const Size(1000, 720));
    expect(tester.takeException(), isNull);
    // Under 1100 px the times give the seek bar their room.
    expect(find.text('0:30'), findsNothing);
    expect(find.byTooltip('Shuffle is off (Ctrl+S)'), findsOneWidget);
    final closed = find.ancestor(
      of: find.bySemanticsLabel('Volume'),
      matching: find.byType(AnimatedContainer),
    );
    expect(tester.getSize(closed.first).width, 0);
  });

  testWidgets('a toast from a page floats above the bar', (tester) async {
    await pump(tester, waiting());
    final page = tester.element(find.byType(TextField));
    unawaited(showToast(page, 'Added to Road trip'));
    await tester.pumpAndSettle();
    final toast = tester.getRect(
      find
          .ancestor(
            of: find.text('Added to Road trip'),
            matching: find.byType(Material),
          )
          .first,
    );
    final bar = tester.getRect(find.byType(MiniBar));
    expect(toast.bottom, lessThanOrEqualTo(bar.top));
    // Still centred in the window.
    expect(toast.center.dx, closeTo(640, 1));
  });

  testWidgets('a narrower bar sheds parts in steps', (tester) async {
    await pump(tester, waiting(), size: const Size(760, 720));
    expect(find.byType(SeekBar), findsOneWidget);
    expect(find.text('0:30'), findsNothing);
    expect(find.byTooltip('Equalizer (Ctrl+E)'), findsNothing);
    expect(find.byTooltip('Shuffle is off (Ctrl+S)'), findsNothing);

    await pump(tester, waiting(), size: const Size(520, 720));
    expect(find.byType(SeekBar), findsNothing);
    expect(find.byKey(const Key('mini-bar-progress')), findsOneWidget);
    expect(find.byTooltip('Previous (Ctrl+←)'), findsOneWidget);

    await pump(tester, waiting(), size: const Size(360, 720));
    expect(find.byTooltip('Previous (Ctrl+←)'), findsNothing);
    expect(find.byTooltip('Queue'), findsOneWidget);
  });
}
