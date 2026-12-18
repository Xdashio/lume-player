import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/open_files/data/file_picker.dart';
import 'package:lume/features/video_player/application/subtitle_style.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/panel/subtitle_sync_page.dart';
import 'package:lume/features/video_player/presentation/panel/subtitles_page.dart';
import 'package:lume/features/video_player/presentation/player_screen.dart'
    show PanelStart, panelAfterPress;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

import 'support/fake_os_client.dart';

class MockPlayer extends Mock implements Player {}

class FakePicker implements FilePicker {
  @override
  Future<String?> pickFolder() async => null;

  @override
  Future<String?> pickPlaylistFile({required String label}) async => null;

  @override
  Future<String?> savePlaylistFile({required String suggestedName}) async =>
      null;

  List<String> result = const [];
  int calls = 0;

  @override
  Future<List<String>> pickVideos({required String label}) async => const [];

  @override
  Future<List<String>> pickSubtitles({required String label}) async {
    calls++;
    return result;
  }
}

const _tracks = Tracks(
  subtitle: [
    SubtitleTrack('auto', null, null),
    SubtitleTrack('no', null, null),
    SubtitleTrack('1', 'SDH', 'eng'),
    SubtitleTrack('2', null, 'jpn'),
    SubtitleTrack('3', 'movie.fr.srt', 'fre', uri: true),
  ],
);

void main() {
  late FakeEngine engine;
  late ProviderContainer container;
  late AppDatabase database;
  late FakePicker picker;
  late Directory dir;
  late String srtPath;

  PlayerState read() => container.read(playerControllerProvider);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  setUp(() {
    database = AppDatabase.forTesting();
    picker = FakePicker();
    dir = Directory.systemTemp.createTempSync('lume_subs_');
    srtPath = (File('${dir.path}/film.srt')..writeAsStringSync('x')).path;
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        appDatabaseProvider.overrideWithValue(database),
        filePickerProvider.overrideWithValue(picker),
        ...onlineOverrides(FakeOsClient(), dir),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
    await database.close();
    dir.deleteSync(recursive: true);
  });

  Future<void> pump(
    WidgetTester tester, {
    Tracks tracks = _tracks,
    String selected = '1',
  }) async {
    tester.view
      ..physicalSize = const Size(800, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: FloatingPanel(home: panelHomePage(), semanticLabel: 'p'),
            ),
          ),
        ),
      ),
    );
    engine
      ..emit(const EngineEvent.duration(Duration(minutes: 1)))
      ..emit(EngineEvent.tracks(tracks))
      ..emit(
        EngineEvent.track(
          Track(
            audio: const AudioTrack('no', null, null),
            subtitle: SubtitleTrack(selected, null, null),
          ),
        ),
      );
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('Subtitles'));
    await tester.pumpAndSettle();
    engine.clearCalls();
  }

  PanelRow row(WidgetTester tester, String label) => tester.widget<PanelRow>(
    find.ancestor(of: find.text(label), matching: find.byType(PanelRow)),
  );

  testWidgets('CC opens the panel straight on the Subtitles page (P8-08)', (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(800, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Center(
              child: Builder(
                builder: (context) => FloatingPanel(
                  home: subtitlesPage(AppLocalizations.of(context)),
                  semanticLabel: 'p',
                ),
              ),
            ),
          ),
        ),
      ),
    );
    engine
      ..emit(const EngineEvent.duration(Duration(minutes: 1)))
      ..emit(const EngineEvent.tracks(_tracks));
    await tester.pumpAndSettle();

    expect(find.text('Subtitles'), findsOneWidget);
    // It is the panel's first page, so there is nothing to go back to.
    expect(find.byTooltip('Back'), findsNothing);
    for (final label in [
      'Off',
      'Upload subtitle file',
      'Sync subtitle to audio',
      'Search online',
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
  });

  test('CC and gear: same button closes, other button switches', () {
    expect(panelAfterPress(null, PanelStart.subtitles), PanelStart.subtitles);
    expect(panelAfterPress(PanelStart.subtitles, PanelStart.subtitles), isNull);
    expect(
      panelAfterPress(PanelStart.home, PanelStart.subtitles),
      PanelStart.subtitles,
    );
    expect(
      panelAfterPress(PanelStart.subtitles, PanelStart.home),
      PanelStart.home,
    );
    expect(panelAfterPress(PanelStart.home, PanelStart.home), isNull);
  });

  testWidgets('lists Off and the real tracks with ✓ on the one shown', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Off'), findsOneWidget);
    expect(find.text('English (SDH)'), findsOneWidget);
    expect(find.text('Japanese'), findsOneWidget);
    expect(find.text('French — external'), findsOneWidget);
    expect(find.text('Track auto'), findsNothing);
    expect(row(tester, 'English (SDH)').selected, isTrue);
    expect(row(tester, 'Off').selected, isFalse);
    expect(find.text('Upload subtitle file'), findsOneWidget);
    expect(find.text('Sync subtitle to audio'), findsOneWidget);
    expect(find.text('Search online'), findsOneWidget);
  });

  testWidgets('picking a track switches to it and shows subtitles', (
    tester,
  ) async {
    await pump(tester);
    container.read(playerControllerProvider.notifier).toggleSubtitles();
    await tester.pump();
    expect(row(tester, 'Off').selected, isTrue, reason: 'hidden reads as Off');
    await tester.tap(find.text('Japanese'));
    await tester.pump();
    expect(calls(), contains('setSubtitleTrack([2])'));
    expect(read().selectedSubtitleId, '2');
    expect(read().subtitlesVisible, isTrue);
    expect(row(tester, 'Japanese').selected, isTrue);
    expect(row(tester, 'English (SDH)').selected, isFalse);
  });

  testWidgets('Off turns the track off', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Off'));
    await tester.pump();
    expect(calls(), contains('setSubtitleTrack([null])'));
    expect(read().selectedSubtitleId, 'no');
    expect(row(tester, 'Off').selected, isTrue);
  });

  testWidgets('a video with no subtitles says so', (tester) async {
    await pump(tester, tracks: const Tracks(), selected: 'no');
    expect(find.text('This video has no subtitles'), findsOneWidget);
    expect(row(tester, 'Off').selected, isTrue);
  });

  testWidgets('Upload subtitle file loads the picked file', (tester) async {
    await pump(tester);
    engine.properties['sid'] = '3';
    picker.result = [srtPath];
    await tester.tap(find.text('Upload subtitle file'));
    // The open checks the file on disk, which fake time doesn't wait for.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
    expect(picker.calls, 1);
    expect(calls(), contains('command([[sub-add, $srtPath, select]])'));
    expect(read().selectedSubtitleId, '3');
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('Search online opens its page', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Search online'));
    await tester.pumpAndSettle();
    expect(find.text('Movie or show title'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Off'), findsOneWidget);
  });

  group('Subtitle style page', () {
    SubtitleStyleSetting style() =>
        container.read(subtitleStyleControllerProvider);

    Future<void> tap(WidgetTester tester, Finder finder) async {
      await tester.ensureVisible(finder);
      await tester.pumpAndSettle();
      await tester.tap(finder);
      await tester.pump();
    }

    Future<void> open(WidgetTester tester) async {
      await pump(tester);
      await tester.tap(find.text('Customize'));
      await tester.pumpAndSettle();
    }

    testWidgets('Customize opens it with every control', (tester) async {
      await open(tester);
      expect(find.text('Subtitle style'), findsOneWidget);
      for (final label in [
        'Size',
        'Color',
        'Outline',
        'Background',
        'Background opacity',
        'Position',
        'Override ASS styles',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(find.text('100%'), findsWidgets); // size 46, opacity max
      expect(find.text('70%'), findsOneWidget); // box opacity
      expect(find.text('95'), findsOneWidget);
      expect(container.read(subtitleStylePreviewProvider), isTrue);
    });

    testWidgets('changes apply at once, then save as the default', (
      tester,
    ) async {
      await open(tester);
      await tap(tester, find.byTooltip('Yellow'));
      expect(style().color, '#FFE14D');

      // Background off hides its opacity.
      await tap(tester, find.text('Background'));
      await tester.pumpAndSettle();
      expect(style().box, isFalse);
      expect(find.text('Background opacity'), findsNothing);

      await tap(tester, find.text('Override ASS styles'));
      expect(style().assOverride, isTrue);

      // Saved once the changes stop.
      await tester.pump(subtitleStyleSaveDelay);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 300)),
      );
      await tester.pump();
      final saved = await tester.runAsync(
        () => SettingsService(database).loadAll(),
      );
      final value = saved!.valueOrNull!.subsStyle;
      expect(value.color, '#FFE14D');
      expect(value.box, isFalse);
      expect(value.assOverride, isTrue);
    });

    testWidgets('Reset brings the standard look back', (tester) async {
      await open(tester);
      final reset = find.widgetWithText(TextButton, 'Reset');
      expect(tester.widget<TextButton>(reset).onPressed, isNull);
      await tap(tester, find.byTooltip('Cyan'));
      expect(tester.widget<TextButton>(reset).onPressed, isNotNull);
      await tap(tester, reset);
      expect(style(), const SubtitleStyleSetting());
    });

    testWidgets('leaving the page ends the preview line', (tester) async {
      await open(tester);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(container.read(subtitleStylePreviewProvider), isFalse);
    });
  });

  testWidgets('Sync page shifts subtitles by its steps and resets', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Sync subtitle to audio'));
    await tester.pumpAndSettle();
    expect(find.text('0.0s'), findsOneWidget);
    expect(find.text('Subtitle offset'), findsOneWidget);
    for (final label in ['-1.0s', '-0.1s', '+0.1s', '+1.0s']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }

    await tester.tap(find.text('+1.0s'));
    await tester.pump();
    await tester.tap(find.text('+0.1s'));
    await tester.pump();
    await tester.tap(find.text('+0.1s'));
    await tester.pump();
    await tester.tap(find.text('-0.1s'));
    await tester.pump();
    expect(calls(), [
      'setProperty([sub-delay, 1.0])',
      'setProperty([sub-delay, 1.1])',
      'setProperty([sub-delay, 1.2])',
      'setProperty([sub-delay, 1.1])',
    ]);
    expect(find.text('+1.1s'), findsOneWidget);

    await tester.tap(find.text('Reset'));
    await tester.pump();
    expect(calls().last, 'setProperty([sub-delay, 0.0])');
    expect(find.text('0.0s'), findsOneWidget);
    final reset = tester.widget<TextButton>(
      find.ancestor(of: find.text('Reset'), matching: find.byType(TextButton)),
    );
    expect(reset.onPressed, isNull, reason: 'nothing to reset at 0');

    final start = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Start sync'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(start.onPressed, isNotNull, reason: 'Start sync runs alass');
  });

  testWidgets("Sync page follows mpv's offset, and the row shows it", (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Sync subtitle to audio'));
    await tester.pumpAndSettle();
    // Z/X or a restored offset reach the page through mpv's report.
    engine.emit(const EngineEvent.subDelay(-0.5));
    // The event arrives during the first frame; the second shows it.
    await tester.pump();
    await tester.pump();
    expect(find.text('-0.5s'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(row(tester, 'Sync subtitle to audio').value, '-0.5s');
  });

  test('formatOffsetStep', () {
    expect(subtitleOffsetSteps.map(formatOffsetStep), [
      '-1.0s',
      '-0.1s',
      '+0.1s',
      '+1.0s',
    ]);
  });

  test('heardNowDelay', () {
    // A line written for 2.0 s, heard at 3.25 s: shift it 1.25 s later.
    expect(heardNowDelay(position: 3.25, lineStart: 2), 1.25);
    // Heard before the line's own time: shift it earlier.
    expect(heardNowDelay(position: 7.5, lineStart: 8), -0.5);
    expect(heardNowDelay(position: 3, lineStart: null), isNull);
    expect(heardNowDelay(position: null, lineStart: 2), isNull);
  });

  testWidgets('Line heard now moves the line on screen to now', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.text('Sync subtitle to audio'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('sync-deep-hint')), findsOneWidget);
    expect(
      find.text('Slower. Also handles ad breaks and cut scenes.'),
      findsOneWidget,
    );

    engine
      ..properties['time-pos'] = '12.500000'
      ..properties['sub-start'] = '10.000000';
    engine.clearCalls();
    await tester.tap(find.byKey(const ValueKey('sync-heard-now')));
    await tester.pump();
    expect(calls(), contains('setProperty([sub-delay, 2.5])'));
    expect(find.text('+2.5s'), findsOneWidget);

    // No line on screen: the next line is brought to now.
    engine
      ..properties.remove('sub-start')
      ..properties['sub-delay'] = '-4.000000';
    engine.clearCalls();
    await tester.tap(find.byKey(const ValueKey('sync-heard-now')));
    await tester.pump();
    expect(calls(), contains('command([[sub-step, 1]])'));
    expect(find.text('-4.0s'), findsOneWidget);
  });

  test('shownSubtitleId', () {
    const state = PlayerState(tracks: _tracks, selectedSubtitleId: '2');
    expect(shownSubtitleId(state), '2');
    expect(shownSubtitleId(state.copyWith(subtitlesVisible: false)), isNull);
    expect(shownSubtitleId(state.copyWith(selectedSubtitleId: 'no')), isNull);
    expect(shownSubtitleId(state.copyWith(selectedSubtitleId: '9')), isNull);
  });
}
