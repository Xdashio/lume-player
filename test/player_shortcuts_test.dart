import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/presentation/widgets/player_osd.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

const _tenMinutes = Duration(minutes: 10);

void main() {
  late FakeEngine engine;
  late ProviderContainer container;
  late List<String> messages;
  late int fullscreen;
  late int panelToggles;
  late int miniToggles;

  PlayerState read() => container.read(playerControllerProvider);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  setUp(() {
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [playerEngineProvider.overrideWithValue(engine)],
    );
    messages = [];
    fullscreen = 0;
    panelToggles = 0;
    miniToggles = 0;
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
  });

  Future<void> pump(
    WidgetTester tester, {
    bool isFullscreen = false,
    bool isPanelOpen = false,
    bool isMiniPlayer = false,
  }) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PlayerShortcuts(
            onMessage: messages.add,
            onToggleFullscreen: () => fullscreen++,
            isFullscreen: isFullscreen,
            isPanelOpen: isPanelOpen,
            onTogglePanel: () => panelToggles++,
            isMiniPlayer: isMiniPlayer,
            onToggleMiniPlayer: () => miniToggles++,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// A loaded 10-minute video, playing or paused.
  Future<void> load(WidgetTester tester, {bool playing = true}) async {
    engine
      ..emit(const EngineEvent.duration(_tenMinutes))
      ..emit(EngineEvent.playing(playing));
    await tester.pump(const Duration(milliseconds: 20));
    engine.clearCalls();
  }

  Future<void> press(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool shift = false,
  }) async {
    if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(key);
    if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump(const Duration(milliseconds: 20));
  }

  group('key map', () {
    test('every docs/08 video key has an intent', () {
      // SingleActivator has no ==, so match on its key and Shift.
      Intent? intentFor(LogicalKeyboardKey key, {bool shift = false}) {
        for (final entry in playerShortcuts.entries) {
          final activator = entry.key as SingleActivator;
          if (activator.trigger == key && activator.shift == shift) {
            return entry.value;
          }
        }
        return null;
      }

      expect(intentFor(LogicalKeyboardKey.space), isA<PlayPauseIntent>());
      expect(intentFor(LogicalKeyboardKey.keyK), isA<PlayPauseIntent>());
      expect(intentFor(LogicalKeyboardKey.keyS), isA<ScreenshotIntent>());
      expect(intentFor(LogicalKeyboardKey.keyP), isA<MiniPlayerIntent>());
      expect(intentFor(LogicalKeyboardKey.keyG), isA<SettingsPanelIntent>());
      expect(
        (intentFor(LogicalKeyboardKey.arrowLeft, shift: true)! as SeekByIntent)
            .seconds,
        -60,
      );
      expect(
        (intentFor(LogicalKeyboardKey.numpad7)! as SeekPercentIntent).tenths,
        7,
      );
    });
  });

  group('keys reach the player', () {
    testWidgets('Space and K play and pause', (tester) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.space);
      expect(calls(), ['pause([])']);

      engine
        ..clearCalls()
        ..emit(const EngineEvent.playing(false));
      await tester.pump(const Duration(milliseconds: 20));
      await press(tester, LogicalKeyboardKey.keyK);
      expect(calls(), ['play([])']);
    });

    testWidgets('arrows seek the seek step, J/L 10s, Shift 60s', (
      tester,
    ) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.arrowRight);
      await press(tester, LogicalKeyboardKey.arrowLeft);
      await press(tester, LogicalKeyboardKey.keyL);
      await press(tester, LogicalKeyboardKey.keyJ);
      await press(tester, LogicalKeyboardKey.arrowRight, shift: true);
      await press(tester, LogicalKeyboardKey.arrowLeft, shift: true);
      expect(calls(), [
        'command([[seek, 10, relative]])',
        'command([[seek, -10, relative]])',
        'command([[seek, 10, relative]])',
        'command([[seek, -10, relative]])',
        'command([[seek, 60, relative]])',
        'command([[seek, -60, relative]])',
      ]);
      expect(messages, [
        'Forward 10s',
        'Back 10s',
        'Forward 10s',
        'Back 10s',
        'Forward 60s',
        'Back 60s',
      ]);
    });

    testWidgets('number keys jump to a tenth of the video', (tester) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.digit4);
      await press(tester, LogicalKeyboardKey.digit0);
      expect(calls(), ['seek([0:04:00.000000])', 'seek([0:00:00.000000])']);
      expect(messages, ['Jump to 4:00', 'Jump to 0:00']);
    });

    testWidgets('comma and period step frames only while paused', (
      tester,
    ) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.period);
      expect(calls(), isEmpty);

      engine.emit(const EngineEvent.playing(false));
      await tester.pump(const Duration(milliseconds: 20));
      await press(tester, LogicalKeyboardKey.period);
      await press(tester, LogicalKeyboardKey.comma);
      expect(calls(), [
        'command([[frame-step]])',
        'command([[frame-back-step]])',
      ]);
    });

    testWidgets('up/down change volume by 5, M mutes', (tester) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowDown);
      await press(tester, LogicalKeyboardKey.arrowUp);
      await press(tester, LogicalKeyboardKey.keyM);
      expect(calls(), [
        'setVolume([95.0])',
        'setVolume([90.0])',
        'setVolume([95.0])',
        'setProperty([mute, yes])',
      ]);
      expect(messages, ['Volume 95%', 'Volume 90%', 'Volume 95%', 'Muted']);
    });

    testWidgets('volume stops at 100 until boost arrives', (tester) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(read().volume, 100);
      expect(messages.last, 'Volume 100%');
    });

    testWidgets('F toggles fullscreen; Esc leaves it only when on', (
      tester,
    ) async {
      await pump(tester);
      await press(tester, LogicalKeyboardKey.keyF);
      await press(tester, LogicalKeyboardKey.escape);
      expect(fullscreen, 1);

      await pump(tester, isFullscreen: true);
      await press(tester, LogicalKeyboardKey.escape);
      expect(fullscreen, 2);
    });

    testWidgets('brackets step speed, Backspace resets', (tester) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.bracketRight);
      await press(tester, LogicalKeyboardKey.bracketRight);
      await press(tester, LogicalKeyboardKey.bracketLeft);
      await press(tester, LogicalKeyboardKey.backspace);
      expect(calls(), [
        'setRate([1.25])',
        'setRate([1.5])',
        'setRate([1.25])',
        'setRate([1.0])',
      ]);
      expect(messages, [
        'Speed 1.25x',
        'Speed 1.5x',
        'Speed 1.25x',
        'Speed 1x',
      ]);
    });

    testWidgets('Z/X shift subtitles 0.1s, with Shift 1s', (tester) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.keyX);
      await press(tester, LogicalKeyboardKey.keyX);
      await press(tester, LogicalKeyboardKey.keyX);
      await press(tester, LogicalKeyboardKey.keyZ, shift: true);
      expect(calls(), [
        'setProperty([sub-delay, 0.1])',
        'setProperty([sub-delay, 0.2])',
        'setProperty([sub-delay, 0.3])',
        'setProperty([sub-delay, -0.7])',
      ]);
      expect(messages, [
        'Subtitle offset +0.1s',
        'Subtitle offset +0.2s',
        'Subtitle offset +0.3s',
        'Subtitle offset -0.7s',
      ]);
    });

    testWidgets('C hides and shows subtitles', (tester) async {
      await pump(tester);
      await press(tester, LogicalKeyboardKey.keyC);
      expect(read().subtitlesVisible, isFalse);
      await press(tester, LogicalKeyboardKey.keyC);
      expect(read().subtitlesVisible, isTrue);
      expect(messages, ['Subtitles off', 'Subtitles on']);
    });

    testWidgets('V cycles subtitle tracks and off; B cycles audio', (
      tester,
    ) async {
      await pump(tester);
      await load(tester);
      engine
        ..emit(
          const EngineEvent.tracks(
            Tracks(
              audio: [
                AudioTrack('auto', null, null),
                AudioTrack('1', null, 'jpn'),
                AudioTrack('2', 'Commentary', 'eng'),
              ],
              subtitle: [
                SubtitleTrack('auto', null, null),
                SubtitleTrack('no', null, null),
                SubtitleTrack('1', null, 'eng'),
                SubtitleTrack('2', null, null),
              ],
            ),
          ),
        )
        ..emit(
          const EngineEvent.track(
            Track(
              audio: AudioTrack('1', null, null),
              subtitle: SubtitleTrack('1', null, null),
            ),
          ),
        );
      await tester.pump(const Duration(milliseconds: 20));
      engine.clearCalls();

      await press(tester, LogicalKeyboardKey.keyV);
      await press(tester, LogicalKeyboardKey.keyV);
      await press(tester, LogicalKeyboardKey.keyV);
      await press(tester, LogicalKeyboardKey.keyB);
      await press(tester, LogicalKeyboardKey.keyB);
      expect(calls(), [
        'setSubtitleTrack([2])',
        'setSubtitleTrack([null])',
        'setSubtitleTrack([1])',
        'setAudioTrack([2])',
        'setAudioTrack([1])',
      ]);
      expect(messages, [
        'Subtitles: Track 2',
        'Subtitles off',
        'Subtitles: English',
        'Audio: English (Commentary)',
        'Audio: Japanese',
      ]);
    });

    testWidgets('V says when there are no subtitles', (tester) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.keyV);
      expect(calls(), isEmpty);
      expect(messages, ['No subtitles']);
    });

    testWidgets('N and Shift+N move through the opened files', (tester) async {
      await pump(tester);
      // Three files opened together, the middle one playing.
      engine.emit(
        EngineEvent.playlist(
          Playlist([
            Media('/v/a.mkv'),
            Media('/v/b.mkv'),
            Media('/v/c.mkv'),
          ], index: 1),
        ),
      );
      await tester.pump(const Duration(milliseconds: 20));
      engine.clearCalls();
      await press(tester, LogicalKeyboardKey.keyN);
      await press(tester, LogicalKeyboardKey.keyN, shift: true);
      expect(calls(), [
        'command([[playlist-next, weak]])',
        'command([[playlist-prev, weak]])',
      ]);
    });

<<<<<<< HEAD
    testWidgets('S does nothing yet', (tester) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.keyS);
=======
    testWidgets('P does nothing yet', (tester) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.keyP);
>>>>>>> origin/p8/03-video-extras
      expect(calls(), isEmpty);
      expect(messages, isEmpty);
    });

    testWidgets('P turns the mini-player on and off', (tester) async {
      await pump(tester);
      await load(tester);
      await press(tester, LogicalKeyboardKey.keyP);
      expect(miniToggles, 1);
      await pump(tester, isMiniPlayer: true);
      await press(tester, LogicalKeyboardKey.keyP);
      expect(miniToggles, 2);
      expect(calls(), isEmpty);
    });

    testWidgets('Esc leaves the mini-player after the panel', (tester) async {
      await pump(tester);
      await press(tester, LogicalKeyboardKey.escape);
      expect(miniToggles, 0);

      await pump(tester, isMiniPlayer: true, isPanelOpen: true);
      await press(tester, LogicalKeyboardKey.escape);
      expect(panelToggles, 1);
      expect(miniToggles, 0);

      await pump(tester, isMiniPlayer: true);
      await press(tester, LogicalKeyboardKey.escape);
      expect(miniToggles, 1);
      expect(fullscreen, 0);
    });

    testWidgets('G opens and closes the settings panel', (tester) async {
      await pump(tester);
      await press(tester, LogicalKeyboardKey.keyG);
      expect(panelToggles, 1);
      expect(calls(), isEmpty);
    });

    testWidgets('Esc closes the panel before leaving fullscreen', (
      tester,
    ) async {
      await pump(tester, isFullscreen: true, isPanelOpen: true);
      await press(tester, LogicalKeyboardKey.escape);
      expect(panelToggles, 1);
      expect(fullscreen, 0);
    });

    testWidgets('keys work again after a panel control had focus', (
      tester,
    ) async {
      final control = FocusNode();
      addTearDown(control.dispose);
      Widget screen({required bool open}) => UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PlayerShortcuts(
            onMessage: messages.add,
            onToggleFullscreen: () => fullscreen++,
            isFullscreen: false,
            isPanelOpen: open,
            onTogglePanel: () => panelToggles++,
            child: open
                ? Focus(focusNode: control, child: const SizedBox.expand())
                : const SizedBox.expand(),
          ),
        ),
      );
      await tester.pumpWidget(screen(open: true));
      control.requestFocus();
      await tester.pump();
      await tester.pumpWidget(screen(open: false));
      await tester.pump();
      await press(tester, LogicalKeyboardKey.keyG);
      expect(panelToggles, 1);
    });

    testWidgets('Esc with the panel closed leaves fullscreen', (tester) async {
      await pump(tester, isFullscreen: true);
      await press(tester, LogicalKeyboardKey.escape);
      expect(panelToggles, 0);
      expect(fullscreen, 1);
    });
  });

  group('PlayerOsd', () {
    testWidgets('shows a note for a second, a new one restarts the time', (
      tester,
    ) async {
      final osd = OsdController();
      addTearDown(osd.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Stack(children: [PlayerOsd(controller: osd)]),
        ),
      );
      double opacity() =>
          tester.widget<AnimatedOpacity>(find.byType(AnimatedOpacity)).opacity;

      osd.show('Volume 80%');
      await tester.pump();
      expect(find.text('Volume 80%'), findsOneWidget);
      expect(opacity(), 1);

      await tester.pump(const Duration(milliseconds: 700));
      osd.show('Volume 85%');
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.text('Volume 85%'), findsOneWidget);
      expect(opacity(), 1);

      await tester.pump(const Duration(milliseconds: 400));
      expect(opacity(), 0);
    });
  });

  group('formatting', () {
    test('offset and speed', () {
      expect(formatOffset(0.3), '+0.3');
      expect(formatOffset(-1), '-1.0');
      expect(formatOffset(0), '0.0');
      expect(formatSpeed(1.5), '1.5');
      expect(formatSpeed(0.25), '0.25');
      expect(formatSpeed(2), '2');
    });
  });
}
