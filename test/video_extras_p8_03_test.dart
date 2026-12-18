import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/natural_sort.dart';
import 'package:lume/core/pictures_dir.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
import 'package:lume/features/video_player/application/folder_playlist.dart';
import 'package:lume/features/video_player/application/screenshots.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart';
import 'package:lume/features/video_player/presentation/widgets/video_context_menu.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

class MockPlayer extends Mock implements Player {}

/// Writes the file mpv would write for `screenshot-to-file`.
class _ShotEngine extends FakeEngine {
  _ShotEngine({super.player});

  @override
  Future<void> command(List<String> args) async {
    await super.command(args);
    if (args.first == 'screenshot-to-file') {
      File(args[1]).writeAsStringSync('png');
    }
  }
}

void main() {
  group('natural sort', () {
    test('numbers sort by value, letters without case', () {
      final names = [
        'Show S01E10.mkv',
        'show S01E02.mkv',
        'Show S01E01.mkv',
        'Show S01E1.mkv',
        'Extras.mkv',
        'Episode 100.mkv',
        'Episode 9.mkv',
      ]..sort(compareNatural);
      expect(names, [
        'Episode 9.mkv',
        'Episode 100.mkv',
        'Extras.mkv',
        'Show S01E1.mkv',
        'Show S01E01.mkv',
        'show S01E02.mkv',
        'Show S01E10.mkv',
      ]);
    });

    test('very long numbers do not overflow', () {
      expect(
        compareNatural(
          'a 99999999999999999999999',
          'a 100000000000000000000000',
        ),
        lessThan(0),
      );
    });
  });

  group('Pictures folder', () {
    test('Linux reads XDG_PICTURES_DIR from user-dirs.dirs', () {
      expect(
        picturesDirectory(
          environment: {'HOME': '/home/sam'},
          userDirs: '# comment\nXDG_PICTURES_DIR="\$HOME/Bilder"\n',
          isWindows: false,
        ),
        '/home/sam/Bilder',
      );
    });

    test('Linux falls back to ~/Pictures', () {
      expect(
        picturesDirectory(
          environment: {'HOME': '/home/sam'},
          userDirs: 'XDG_PICTURES_DIR="\$HOME/"\n',
          isWindows: false,
        ),
        '/home/sam/Pictures',
      );
      expect(
        picturesDirectory(
          environment: {'HOME': '/home/sam'},
          userDirs: '',
          isWindows: false,
        ),
        '/home/sam/Pictures',
      );
    });

    test('Windows uses the profile Pictures folder', () {
      expect(
        picturesDirectory(
          environment: {'USERPROFILE': r'C:\Users\Sam'},
          isWindows: true,
        ),
        r'C:\Users\Sam\Pictures',
      );
    });
  });

  group('screenshot names', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('lume_shot_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('name and time in the video', () {
      expect(
        screenshotFileName(
          '/films/Big Buck Bunny.mkv',
          const Duration(hours: 1, minutes: 2, seconds: 3, milliseconds: 900),
        ),
        'Big Buck Bunny 01-02-03.png',
      );
    });

    test('a taken name gets a number', () {
      File(p.join(dir.path, 'a 00-00-01.png')).writeAsStringSync('x');
      File(p.join(dir.path, 'a 00-00-01 (2).png')).writeAsStringSync('x');
      expect(
        uniquePath(dir.path, 'a 00-00-01.png'),
        p.join(dir.path, 'a 00-00-01 (3).png'),
      );
    });
  });

  group('folder playlist', () {
    late Directory dir;
    late FakeEngine engine;
    late ProviderContainer container;

    String file(String name) {
      final f = File(p.join(dir.path, name))..writeAsStringSync('x');
      return f.path;
    }

    List<String> calls() => engine.calls.map((c) => c.toString()).toList();

    Future<void> settle() => Future<void>.delayed(Duration.zero);

    /// [paths] opened together, the one at [index] playing.
    Future<void> playing(List<String> paths, {int index = 0}) async {
      engine
        ..emit(
          EngineEvent.playlist(
            Playlist([for (final path in paths) Media(path)], index: index),
          ),
        )
        ..emit(const EngineEvent.duration(Duration(minutes: 20)));
      await settle();
      engine.clearCalls();
    }

    FolderPlaylist folder() => container.read(folderPlaylistProvider.notifier);

    setUp(() {
      dir = Directory.systemTemp.createTempSync('lume_folder_');
      final player = MockPlayer();
      when(player.dispose).thenAnswer((_) async {});
      engine = _ShotEngine(player: player);
      container =
          ProviderContainer(
              overrides: [
                playerEngineProvider.overrideWithValue(engine),
                upNextDelayProvider.overrideWithValue(Duration.zero),
                screenshotDirProvider.overrideWithValue(
                  p.join(dir.path, 'Lume'),
                ),
              ],
            )
            ..read(playerControllerProvider)
            ..read(folderPlaylistProvider);
    });

    tearDown(() async {
      container.dispose();
      await engine.dispose();
      dir.deleteSync(recursive: true);
    });

    test('lists only videos, in natural order', () {
      final e2 = file('Show S01E02.mkv');
      final e10 = file('Show S01E10.MP4');
      final e1 = file('Show S01E01.mkv');
      file('Show S01E01.srt');
      file('notes.txt');
      expect(folderVideos(e2), [e1, e2, e10]);
      expect(folderNeighbour(e2, next: true), e10);
      expect(folderNeighbour(e2, next: false), e1);
      expect(folderNeighbour(e10, next: true), isNull);
      expect(folderNeighbour(e1, next: false), isNull);
    });

    test('N opens the next video in the folder', () async {
      final a = file('a.mkv');
      final b = file('b.mkv');
      await playing([a]);
      final step = await folder().step(next: true);
      expect(step.outcome, FolderStepOutcome.opened);
      expect(step.path, b);
      expect(calls().where((c) => c.startsWith('open')), ['open([[$b], 0])']);
    });

    test('nothing past the last or before the first', () async {
      final a = file('a.mkv');
      final b = file('b.mkv');
      await playing([b]);
      expect((await folder().step(next: true)).outcome, FolderStepOutcome.none);
      await playing([a]);
      expect(
        (await folder().step(next: false)).outcome,
        FolderStepOutcome.none,
      );
      expect(calls(), isEmpty);
    });

    test("files opened together move within mpv's playlist", () async {
      final a = file('a.mkv');
      final b = file('b.mkv');
      final c = file('c.mkv');
      await playing([a, b, c], index: 1);
      expect(
        (await folder().step(next: true)).outcome,
        FolderStepOutcome.playlist,
      );
      expect(calls(), ['command([[playlist-next, weak]])']);
      await playing([a, b, c], index: 2);
      expect((await folder().step(next: true)).outcome, FolderStepOutcome.none);
    });

    test(
      'the end of an episode counts down, then starts the next one',
      () async {
        final e1 = file('Show S01E01.mkv');
        final e2 = file('Show S01E02.mkv');
        await playing([e1]);
        engine.emit(const EngineEvent.completed());
        await settle();
        final end = container.read(folderPlaylistProvider);
        expect(end?.next, e2);
        expect(end?.startsAt, isNotNull, reason: 'counts down (UX-03)');
        await settle();
        await settle();
        expect(calls().where((c) => c.startsWith('open')), [
          'open([[$e2], 0])',
        ]);
        expect(container.read(folderPlaylistProvider), isNull);
      },
    );

    test('Cancel keeps the next episode waiting for a press', () async {
      container.dispose();
      container = ProviderContainer(
        overrides: [
          playerEngineProvider.overrideWithValue(engine),
          upNextDelayProvider.overrideWithValue(const Duration(hours: 1)),
        ],
      )..read(folderPlaylistProvider);
      final e1 = file('Show S01E01.mkv');
      final e2 = file('Show S01E02.mkv');
      await playing([e1]);
      engine.emit(const EngineEvent.completed());
      await settle();
      folder().cancelUpNext();
      expect(container.read(folderPlaylistProvider)?.startsAt, isNull);
      expect(container.read(folderPlaylistProvider)?.next, e2);

      await folder().playNext();
      expect(calls().where((c) => c.startsWith('open')), ['open([[$e2], 0])']);
    });

    test('a film stops at the end and offers the next video', () async {
      final a = file('Arrival (2016).mkv');
      final b = file('Blade Runner (1982).mkv');
      await playing([a]);
      engine.emit(const EngineEvent.completed());
      await settle();
      await settle();
      expect(calls().where((c) => c.startsWith('open')), isEmpty);
      final end = container.read(folderPlaylistProvider);
      expect(end?.next, b);
      expect(end?.startsAt, isNull);
    });

    test('the last episode stops at the end with nothing next', () async {
      final e1 = file('Show S01E01.mkv');
      await playing([e1]);
      engine.emit(const EngineEvent.completed());
      await settle();
      expect(calls().where((c) => c.startsWith('open')), isEmpty);
      expect(container.read(folderPlaylistProvider)?.media, e1);
      expect(container.read(folderPlaylistProvider)?.next, isNull);
    });

    test('playing again clears the end', () async {
      final e1 = file('Show S01E01.mkv');
      await playing([e1]);
      engine.emit(const EngineEvent.completed());
      await settle();
      engine.emit(const EngineEvent.playing(true));
      await settle();
      expect(container.read(folderPlaylistProvider), isNull);
    });

    test('a skip past the end while paused still ends it (UX-03)', () async {
      final a = file('Arrival (2016).mkv');
      final b = file('Blade Runner (1982).mkv');
      await playing([a]);
      // mpv holds the last frame and sends no end event.
      engine.emit(
        const EngineEvent.position(
          Duration(minutes: 19, seconds: 59, milliseconds: 900),
        ),
      );
      await Future<void>.delayed(
        atEndWait + positionThrottle + const Duration(milliseconds: 150),
      );
      expect(container.read(folderPlaylistProvider)?.next, b);
    });

    test('passing near the end while playing waits for the end', () async {
      final a = file('Arrival (2016).mkv');
      file('Blade Runner (1982).mkv');
      await playing([a]);
      engine
        ..emit(const EngineEvent.playing(true))
        ..emit(
          const EngineEvent.position(
            Duration(minutes: 19, seconds: 59, milliseconds: 900),
          ),
        );
      await settle();
      engine.emit(const EngineEvent.position(Duration(minutes: 5)));
      await Future<void>.delayed(
        atEndWait + positionThrottle + const Duration(milliseconds: 150),
      );
      expect(container.read(folderPlaylistProvider), isNull);
    });

    test('previous and next buttons follow the folder', () async {
      final a = file('a.mkv');
      final b = file('b.mkv');
      await playing([a]);
      expect(container.read(videoNeighboursProvider), (
        previous: false,
        next: true,
      ));
      await playing([b]);
      expect(container.read(videoNeighboursProvider), (
        previous: true,
        next: false,
      ));
    });

    test('screenshot saves a PNG named after the video', () async {
      final a = file('Big Buck Bunny.mkv');
      await playing([a]);
      engine.emit(const EngineEvent.position(Duration(seconds: 75)));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      final path = await container.read(screenshotTakerProvider).take();
      expect(path, p.join(dir.path, 'Lume', 'Big Buck Bunny 00-01-15.png'));
      expect(File(path!).existsSync(), isTrue);
      expect(calls(), ['command([[screenshot-to-file, $path, video]])']);
    });

    test('no screenshot without a video', () async {
      expect(await container.read(screenshotTakerProvider).take(), isNull);
      expect(calls(), isEmpty);
    });
  });

  group('player keys and menu', () {
    late Directory dir;
    late FakeEngine engine;
    late ProviderContainer container;
    late List<String> messages;
    late int screenshots;
    late List<String> actions;
    late AppDatabase db;

    List<String> calls() => engine.calls.map((c) => c.toString()).toList();

    setUp(() {
      dir = Directory.systemTemp.createTempSync('lume_keys_');
      final player = MockPlayer();
      when(player.dispose).thenAnswer((_) async {});
      engine = FakeEngine(player: player);
      db = AppDatabase.forTesting();
      container = ProviderContainer(
        overrides: [
          playerEngineProvider.overrideWithValue(engine),
          appDatabaseProvider.overrideWithValue(db),
        ],
      );
      messages = [];
      screenshots = 0;
      actions = [];
    });

    tearDown(() async {
      container.dispose();
      await engine.dispose();
      await db.close();
      dir.deleteSync(recursive: true);
    });

    Future<void> pump(WidgetTester tester) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: PlayerShortcuts(
                onMessage: messages.add,
                onToggleFullscreen: () {},
                isFullscreen: false,
                onScreenshot: () => screenshots++,
                child: VideoContextMenu(
                  onScreenshot: () => screenshots++,
                  onToggleFullscreen: () => actions.add('fullscreen'),
                  onMiniPlayer: () => actions.add('mini'),
                  onToggleAlwaysOnTop: () => actions.add('on top'),
                  onSyncToAudio: () => actions.add('sync'),
                  onShowInFolder: () => actions.add('folder'),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> load(
      WidgetTester tester,
      String path, {
      List<AudioTrack> audio = const [
        AudioTrack('auto', null, null),
        AudioTrack('1', null, 'jpn'),
        AudioTrack('2', 'Commentary', 'eng'),
      ],
    }) async {
      // The app keeps both alive while the player shows.
      container
        ..read(folderPlaylistProvider)
        ..read(watchSessionProvider);
      engine
        ..emit(EngineEvent.playlist(Playlist([Media(path)])))
        ..emit(const EngineEvent.duration(Duration(minutes: 10)))
        ..emit(
          EngineEvent.tracks(
            Tracks(
              audio: audio,
              subtitle: const [
                SubtitleTrack('auto', null, null),
                SubtitleTrack('no', null, null),
                SubtitleTrack('1', null, 'eng'),
              ],
            ),
          ),
        );
      await tester.pump(const Duration(milliseconds: 20));
      engine.clearCalls();
    }

    testWidgets('S takes a screenshot', (tester) async {
      await pump(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.pump();
      expect(screenshots, 1);
    });

    testWidgets('N opens the next video and says which', (tester) async {
      final a = File(p.join(dir.path, 'Ep 1.mkv'))..writeAsStringSync('x');
      File(p.join(dir.path, 'Ep 2.mkv')).writeAsStringSync('x');
      await pump(tester);
      await load(tester, a.path);
      await tester.runAsync(() async {
        await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      expect(messages, ['Next: Ep 2']);
    });

    testWidgets('Shift+N on the first video says so', (tester) async {
      final a = File(p.join(dir.path, 'Ep 1.mkv'))..writeAsStringSync('x');
      await pump(tester);
      await load(tester, a.path);
      await tester.runAsync(() async {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await tester.pump();
      expect(messages, ['First video in this folder']);
    });

    Future<void> rightClick(WidgetTester tester) async {
      await tester.tapAt(const Offset(200, 200), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
    }

    testWidgets('right-click shows the menu', (tester) async {
      await pump(tester);
      await rightClick(tester);
      expect(find.text('Subtitles'), findsOneWidget);
      expect(find.text('Audio'), findsOneWidget);
      expect(find.text('Speed'), findsOneWidget);
      expect(find.text('Screenshot'), findsOneWidget);
      await tester.tap(find.text('Screenshot'));
      await tester.pumpAndSettle();
      expect(screenshots, 1);
      expect(find.text('Speed'), findsNothing);
    });

    testWidgets('the menu also has window, sync and folder items (UX-03)', (
      tester,
    ) async {
      await pump(tester);
      for (final (key, action) in [
        ('video-menu-fullscreen', 'fullscreen'),
        ('video-menu-mini-player', 'mini'),
        ('video-menu-always-on-top', 'on top'),
        ('video-menu-sync', 'sync'),
        ('video-menu-show-in-folder', 'folder'),
      ]) {
        await rightClick(tester);
        await tester.tap(find.byKey(ValueKey(key)));
        await tester.pumpAndSettle();
        expect(actions.last, action);
      }
      expect(actions, hasLength(5));
    });

    testWidgets('B with one audio track says so (UX-03)', (tester) async {
      final a = File(p.join(dir.path, 'a.mkv'))..writeAsStringSync('x');
      await pump(tester);
      await load(
        tester,
        a.path,
        audio: const [
          AudioTrack('auto', null, null),
          AudioTrack('1', null, 'eng'),
        ],
      );
      await tester.runAsync(() async {
        await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await tester.pump();
      expect(messages, ['Only one audio track']);
    });

    testWidgets('speed from the menu', (tester) async {
      await pump(tester);
      await rightClick(tester);
      await tester.tap(find.byKey(const ValueKey('video-menu-speed')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('video-menu-speed-1.5')));
      await tester.pumpAndSettle();
      expect(calls(), contains('setRate([1.5])'));
    });

    testWidgets('subtitle and audio tracks from the menu', (tester) async {
      final a = File(p.join(dir.path, 'a.mkv'))..writeAsStringSync('x');
      await pump(tester);
      await load(tester, a.path);
      await rightClick(tester);
      await tester.tap(find.byKey(const ValueKey('video-menu-subtitles')));
      await tester.pumpAndSettle();
      // Only real tracks, with Off.
      expect(find.text('Off'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('video-menu-sub-1')));
      await tester.pumpAndSettle();
      expect(container.read(playerControllerProvider).selectedSubtitleId, '1');

      await rightClick(tester);
      await tester.tap(find.byKey(const ValueKey('video-menu-audio')));
      await tester.pumpAndSettle();
      expect(find.text('Japanese'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('video-menu-audio-2')));
      await tester.pumpAndSettle();
      expect(container.read(playerControllerProvider).selectedAudioId, '2');
    });

    testWidgets('no tracks says so', (tester) async {
      await pump(tester);
      await rightClick(tester);
      await tester.tap(find.byKey(const ValueKey('video-menu-audio')));
      await tester.pumpAndSettle();
      expect(find.text('None in this video'), findsOneWidget);
    });
  });
}
