import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
import 'package:lume/features/video_player/application/mini_player.dart';
import 'package:lume/features/video_player/presentation/widgets/control_bar.dart';
import 'package:lume/features/video_player/presentation/widgets/mini_player_view.dart';
import 'package:lume/features/video_player/presentation/widgets/seek_bar.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// A window that remembers what it was told.
class FakeWindow implements PlayerWindow {
  Rect bounds = const Rect.fromLTWH(100, 50, 1280, 720);
  bool fullscreen = false;
  bool onTop = false;
  bool frameless = false;
  Size minimum = Size.zero;
  Rect? screen;
  final calls = <String>[];

  @override
  Future<Rect?> screenArea() async => screen;

  @override
  Future<Rect> getBounds() async => bounds;

  @override
  Future<void> setBounds(Rect value) async {
    calls.add('bounds');
    bounds = value;
  }

  @override
  Future<bool> isFullScreen() async => fullscreen;

  @override
  Future<void> setFullScreen(bool value) async {
    calls.add('fullscreen $value');
    fullscreen = value;
    if (!value) bounds = const Rect.fromLTWH(100, 50, 1280, 720);
  }

  @override
  Future<void> setAlwaysOnTop(bool value) async {
    calls.add('onTop $value');
    onTop = value;
  }

  @override
  Future<void> setFrameless(bool value) async {
    calls.add('frameless $value');
    frameless = value;
  }

  @override
  Future<void> setMinimumSize(Size value) async => minimum = value;
}

const _tenMinutes = Duration(minutes: 10);

void main() {
  group('MiniPlayerController', () {
    late AppDatabase database;
    late ProviderContainer container;
    late FakeWindow window;

    MiniPlayerController mini() => container.read(miniPlayerProvider.notifier);
    Future<MiniPlayerBounds?> saved() async =>
        (await container.read(settingsServiceProvider).getMiniPlayerBounds())
            .valueOrNull;

    setUp(() {
      database = AppDatabase.forTesting();
      window = FakeWindow();
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(database),
          playerWindowProvider.overrideWithValue(window),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await database.close();
    });

    test('first time: 400×225 in the bottom-right, on top, no frame', () async {
      await mini().enter();
      expect(container.read(miniPlayerProvider), isTrue);
      expect(window.bounds, const Rect.fromLTWH(956, 521, 400, 225));
      expect(window.onTop, isTrue);
      expect(window.frameless, isTrue);
      expect(window.minimum, miniPlayerMinSize);
    });

    test('leaving puts the full window back and saves the place', () async {
      await mini().enter();
      window.bounds = const Rect.fromLTWH(30, 40, 480, 270);
      expect(await mini().exit(), isFalse);

      expect(container.read(miniPlayerProvider), isFalse);
      expect(window.bounds, const Rect.fromLTWH(100, 50, 1280, 720));
      expect(window.onTop, isFalse);
      expect(window.frameless, isFalse);
      expect(window.minimum, Size.zero);
      expect(
        await saved(),
        const MiniPlayerBounds(x: 30, y: 40, width: 480, height: 270),
      );
    });

    test('the next mini-player opens where the last one was', () async {
      await mini().enter();
      window.bounds = const Rect.fromLTWH(30, 40, 480, 270);
      await mini().exit();
      await mini().enter();
      expect(window.bounds, const Rect.fromLTWH(30, 40, 480, 270));
    });

    test('from fullscreen: leaves it, and says so on the way back', () async {
      window.fullscreen = true;
      await mini().enter();
      expect(window.calls.first, 'fullscreen false');
      expect(window.bounds.size, miniPlayerSize);
      expect(await mini().exit(), isTrue);
      expect(window.bounds, const Rect.fromLTWH(100, 50, 1280, 720));
    });

    test('toggle turns it on and off; a second enter does nothing', () async {
      await mini().toggle();
      await mini().enter();
      expect(window.calls.where((c) => c == 'onTop true'), hasLength(1));
      await mini().toggle();
      expect(container.read(miniPlayerProvider), isFalse);
      expect(await mini().exit(), isFalse);
    });

    test('remember saves the place only while on', () async {
      await mini().remember();
      expect(await saved(), isNull);
      await mini().enter();
      window.bounds = const Rect.fromLTWH(5, 6, 320, 180);
      await mini().remember();
      expect(
        await saved(),
        const MiniPlayerBounds(x: 5, y: 6, width: 320, height: 180),
      );
    });
  });

  group('miniPlayerBoundsFor', () {
    const full = Rect.fromLTWH(0, 0, 1920, 1080);

    test('a saved place smaller than the minimum is ignored', () {
      expect(
        miniPlayerBoundsFor(
          full,
          const MiniPlayerBounds(x: 1, y: 2, width: 100, height: 50),
        ),
        const Rect.fromLTWH(1496, 831, 400, 225),
      );
    });

    test("a new one goes to the screen's bottom-right corner (UX-03)", () {
      expect(
        miniPlayerBoundsFor(
          const Rect.fromLTWH(200, 100, 1000, 600),
          null,
          screen: const Rect.fromLTWH(0, 0, 1366, 740),
        ),
        const Rect.fromLTWH(942, 491, 400, 225),
      );
    });

    test('a saved place off every screen goes back to the corner', () {
      const screen = Rect.fromLTWH(0, 0, 1366, 740);
      const full = Rect.fromLTWH(0, 0, 1366, 740);
      expect(
        miniPlayerBoundsFor(
          full,
          const MiniPlayerBounds(x: 2400, y: 300, width: 480, height: 270),
          screen: screen,
        ),
        const Rect.fromLTWH(942, 491, 400, 225),
      );
      expect(
        miniPlayerBoundsFor(
          full,
          const MiniPlayerBounds(x: 40, y: 30, width: 480, height: 270),
          screen: screen,
        ),
        const Rect.fromLTWH(40, 30, 480, 270),
      );
    });
  });

  group('MiniPlayerView', () {
    late int playPause;
    late int restore;
    late int close;
    late int drags;
    late List<Duration> seeks;

    setUp(() {
      playPause = 0;
      restore = 0;
      close = 0;
      drags = 0;
      seeks = [];
    });

    Future<void> pump(WidgetTester tester, {bool playing = true}) async {
      tester.view.physicalSize = const Size(400, 225);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MiniPlayerView(
            state: PlayerState(duration: _tenMinutes, playing: playing),
            video: const SizedBox.expand(),
            onPlayPause: () => playPause++,
            onSeek: seeks.add,
            onRestore: () => restore++,
            onClose: () => close++,
            onStartDrag: () => drags++,
            resizable: false,
          ),
        ),
      );
    }

    double controlsOpacity(WidgetTester tester) => tester
        .widget<AnimatedOpacity>(find.byKey(const ValueKey('mini-controls')))
        .opacity;

    Future<TestGesture> hover(WidgetTester tester) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: const Offset(200, 60));
      await mouse.moveTo(const Offset(200, 70));
      await tester.pumpAndSettle();
      return mouse;
    }

    testWidgets('controls show only while the mouse is over it', (
      tester,
    ) async {
      await pump(tester);
      expect(controlsOpacity(tester), 0);
      final mouse = await hover(tester);
      expect(controlsOpacity(tester), 1);
      await mouse.moveTo(const Offset(-50, -50));
      await tester.pumpAndSettle();
      expect(controlsOpacity(tester), 0);
    });

    testWidgets('play, restore and close buttons', (tester) async {
      await pump(tester);
      await hover(tester);
      expect(find.byTooltip('Pause (Space)'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('mini-play')));
      await tester.tap(find.byTooltip('Back to full window (P)'));
      await tester.tap(find.byTooltip('Close'));
      expect((playPause, restore, close), (1, 1, 1));
    });

    testWidgets('shows Play while paused', (tester) async {
      await pump(tester, playing: false);
      await hover(tester);
      expect(find.byTooltip('Play (Space)'), findsOneWidget);
    });

    testWidgets('the seek bar seeks', (tester) async {
      await pump(tester);
      await hover(tester);
      final bar = tester.getRect(find.byType(SeekBar));
      await tester.tapAt(Offset(bar.left + bar.width / 2, bar.center.dy));
      await tester.pump();
      expect(seeks.single.inSeconds, closeTo(300, 5));
    });

    testWidgets('click plays/pauses, double-click restores, drag moves', (
      tester,
    ) async {
      await pump(tester);
      final video = find.byKey(const ValueKey('mini-video'));
      await tester.tapAt(const Offset(60, 60));
      await tester.pump(kDoubleTapTimeout + const Duration(milliseconds: 50));
      expect(playPause, 1);

      await tester.tapAt(const Offset(60, 60));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(const Offset(60, 60));
      await tester.pumpAndSettle();
      expect(restore, 1);

      await tester.drag(video, const Offset(40, 30));
      await tester.pump(kDoubleTapTimeout);
      expect(drags, 1);
      expect(playPause, 1);
    });
  });

  testWidgets('the control bar button turns the mini-player on', (
    tester,
  ) async {
    var mini = 0;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: ControlBar(
              state: const PlayerState(duration: _tenMinutes),
              isFullscreen: false,
              onPlayPause: () {},
              onSeek: (_) {},
              onSeekRelative: (_) {},
              onVolumeChanged: (_) {},
              onToggleMute: () {},
              onToggleFullscreen: () {},
              onMiniPlayer: () => mini++,
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Mini-player (P)'));
    expect(mini, 1);
  });
}
