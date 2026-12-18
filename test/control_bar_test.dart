import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_slider.dart';
import 'package:lume/features/video_player/presentation/widgets/control_bar.dart';
import 'package:lume/features/video_player/presentation/widgets/seek_bar.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

const _tenMinutes = Duration(minutes: 10);

/// Records every callback the bar fires.
class _Calls {
  int playPause = 0;
  int mute = 0;
  int fullscreen = 0;
  int subtitles = 0;
  int settings = 0;
  int next = 0;
  final seeks = <Duration>[];
  final relative = <int>[];
  final volumes = <double>[];
}

Future<_Calls> _pump(
  WidgetTester tester, {
  PlayerState state = const PlayerState(duration: _tenMinutes),
  bool isFullscreen = false,
  bool withPanelButtons = false,
  bool subtitlesActive = false,
  bool withMiniPlayer = false,
  bool withNext = false,
}) async {
  final calls = _Calls();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        backgroundColor: LumeColors.bg,
        body: Align(
          alignment: Alignment.bottomCenter,
          child: ControlBar(
            state: state,
            isFullscreen: isFullscreen,
            onPlayPause: () => calls.playPause++,
            onSeek: calls.seeks.add,
            onSeekRelative: calls.relative.add,
            onVolumeChanged: calls.volumes.add,
            onToggleMute: () => calls.mute++,
            onToggleFullscreen: () => calls.fullscreen++,
            onSubtitles: withPanelButtons ? () => calls.subtitles++ : null,
            onSettings: withPanelButtons ? () => calls.settings++ : null,
            subtitlesActive: subtitlesActive,
            onMiniPlayer: withMiniPlayer ? () {} : null,
            onNext: withNext ? () => calls.next++ : null,
          ),
        ),
      ),
    ),
  );
  return calls;
}

Rect _seekBar(WidgetTester tester) => tester.getRect(find.byType(SeekBar));

SeekBarPainter _painter(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is SeekBarPainter,
    ),
  );
  return paint.painter! as SeekBarPainter;
}

void main() {
  group('buttons', () {
    testWidgets('previous and next show only with a video beside this one '
        '(UX-03)', (tester) async {
      await _pump(tester);
      expect(find.byKey(const ValueKey('control-next')), findsNothing);

      final calls = await _pump(tester, withNext: true);
      expect(find.byKey(const ValueKey('control-previous')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('control-previous')));
      await tester.tap(find.byKey(const ValueKey('control-next')));
      expect(calls.next, 1, reason: 'previous is inert on the first video');
      Color iconColour(String key) => tester
          .widget<Icon>(
            find.descendant(
              of: find.byKey(ValueKey(key)),
              matching: find.byType(Icon),
            ),
          )
          .color!;
      expect(
        iconColour('control-previous'),
        isNot(iconColour('control-next')),
        reason: 'nothing before the first video: dimmed',
      );
    });

    testWidgets('play shows while paused, pause while playing', (tester) async {
      await _pump(tester);
      expect(find.byTooltip('Play (Space)'), findsOneWidget);

      await _pump(
        tester,
        state: const PlayerState(duration: _tenMinutes, playing: true),
      );
      expect(find.byTooltip('Pause (Space)'), findsOneWidget);
    });

    testWidgets('play/pause, ±10, mute and fullscreen report taps', (
      tester,
    ) async {
      final calls = await _pump(tester);

      await tester.tap(find.byTooltip('Play (Space)'));
      await tester.tap(find.byTooltip('Back 10 seconds (J)'));
      await tester.tap(find.byTooltip('Forward 10 seconds (L)'));
      await tester.tap(find.byTooltip('Mute (M)'));
      await tester.tap(find.byTooltip('Fullscreen (F)'));
      await tester.pump();

      expect(calls.playPause, 1);
      expect(calls.relative, [-10, 10]);
      expect(calls.mute, 1);
      expect(calls.fullscreen, 1);
    });

    testWidgets('fullscreen button offers exit while fullscreen', (
      tester,
    ) async {
      await _pump(tester, isFullscreen: true);
      expect(find.byTooltip('Exit fullscreen (F)'), findsOneWidget);
    });

    testWidgets('buttons without a feature are hidden, not dead', (
      tester,
    ) async {
      await _pump(tester);
      for (final tip in ['Mini-player (P)', 'Subtitles', 'Settings (G)']) {
        expect(find.byTooltip(tip), findsNothing);
      }
    });

    testWidgets('CC and gear report taps; CC shows when its page is open', (
      tester,
    ) async {
      final calls = await _pump(tester, withPanelButtons: true);
      expect(find.byTooltip('Mini-player (P)'), findsNothing);
      await tester.tap(find.byTooltip('Subtitles'));
      await tester.tap(find.byTooltip('Settings (G)'));
      await tester.pump();
      expect(calls.subtitles, 1);
      expect(calls.settings, 1);

      Color? ccColor() => tester
          .widget<Icon>(
            find.descendant(
              of: find.byKey(const ValueKey('control-subtitles')),
              matching: find.byType(Icon),
            ),
          )
          .color;
      expect(ccColor(), LumeColors.textPrimary);
      await _pump(tester, withPanelButtons: true, subtitlesActive: true);
      expect(ccColor(), LumeColors.accent);
    });

    testWidgets('muted shows unmute', (tester) async {
      await _pump(
        tester,
        state: const PlayerState(duration: _tenMinutes, muted: true),
      );
      expect(find.byTooltip('Unmute (M)'), findsOneWidget);
    });
  });

  testWidgets('time reads position / duration', (tester) async {
    await _pump(
      tester,
      state: const PlayerState(
        duration: _tenMinutes,
        position: Duration(minutes: 1, seconds: 5),
      ),
    );
    expect(find.text('1:05 / 10:00'), findsOneWidget);
  });

  group('seek bar', () {
    testWidgets('click seeks to that point', (tester) async {
      final calls = await _pump(tester);
      final bar = _seekBar(tester);

      await tester.tapAt(Offset(bar.left + bar.width / 4, bar.center.dy));
      await tester.pump();

      expect(calls.seeks, hasLength(1));
      expect(
        calls.seeks.single.inMilliseconds,
        closeTo(_tenMinutes.inMilliseconds / 4, 1000),
      );
    });

    testWidgets('drag seeks once, on release', (tester) async {
      final calls = await _pump(tester);
      final bar = _seekBar(tester);
      final y = bar.center.dy;

      final drag = await tester.startGesture(
        Offset(bar.left + bar.width * 0.1, y),
      );
      for (var i = 2; i <= 6; i++) {
        await drag.moveTo(Offset(bar.left + bar.width * i / 10, y));
        await tester.pump();
      }
      expect(calls.seeks, isEmpty);
      // The bar follows the pointer while dragging.
      expect(_painter(tester).played, closeTo(0.6, 0.01));

      await drag.up();
      await tester.pump();
      expect(calls.seeks, hasLength(1));
      expect(
        calls.seeks.single.inMilliseconds,
        closeTo(_tenMinutes.inMilliseconds * 0.6, 1000),
      );
    });

    testWidgets('does nothing before media is loaded', (tester) async {
      final calls = await _pump(tester, state: const PlayerState());
      final bar = _seekBar(tester);
      await tester.tapAt(bar.center);
      await tester.pump();
      expect(calls.seeks, isEmpty);
    });

    testWidgets('hover grows the track and shows a time bubble', (
      tester,
    ) async {
      await _pump(tester);
      final bar = _seekBar(tester);
      expect(_painter(tester).thickness, LumeSizes.seekBar);

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: Offset.zero);
      await mouse.moveTo(bar.center);
      await tester.pumpAndSettle();

      expect(_painter(tester).thickness, LumeSizes.seekBarHover);
      expect(_painter(tester).showKnob, isTrue);
      expect(find.text('5:00'), findsOneWidget);

      await mouse.moveTo(Offset.zero);
      await tester.pumpAndSettle();
      expect(_painter(tester).thickness, LumeSizes.seekBar);
      expect(find.text('5:00'), findsNothing);
    });

    testWidgets('paints buffered and played fractions', (tester) async {
      await _pump(
        tester,
        state: const PlayerState(
          duration: _tenMinutes,
          position: Duration(minutes: 3),
          buffered: 0.5,
        ),
      );
      final painter = _painter(tester);
      expect(painter.played, closeTo(0.3, 0.001));
      expect(painter.buffered, 0.5);
    });
  });

  testWidgets('volume slider expands on hover and sets volume', (tester) async {
    final calls = await _pump(
      tester,
      state: const PlayerState(duration: _tenMinutes, volume: 20),
    );
    final slider = find.byType(LumeSlider);
    final clip = find.ancestor(of: slider, matching: find.byType(ClipRect));
    expect(tester.getSize(clip.first).width, 0);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byTooltip('Mute (M)')));
    await tester.pumpAndSettle();
    expect(tester.getSize(clip.first).width, LumeSizes.volumeSlider);

    // Stay inside the volume group while clicking the slider's middle.
    final rect = tester.getRect(slider);
    await mouse.moveTo(rect.center);
    await tester.pumpAndSettle();
    await tester.tapAt(rect.center);
    await tester.pump();

    expect(calls.volumes, isNotEmpty);
    expect(calls.volumes.last, closeTo(50, 1));
  });

  testWidgets('every control bar button is labelled, with its shortcut '
      '(P8-04)', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pump(tester, withPanelButtons: true, withMiniPlayer: true);

    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    for (final tip in [
      'Play (Space)',
      'Back 10 seconds (J)',
      'Forward 10 seconds (L)',
      'Mute (M)',
      'Mini-player (P)',
      // The CC button opens the Subtitles page; C itself toggles them (P8-08).
      'Subtitles',
      'Settings (G)',
      'Fullscreen (F)',
    ]) {
      expect(find.semantics.byLabel(tip), findsOne, reason: tip);
    }
    semantics.dispose();
  });
}
