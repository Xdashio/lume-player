import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/open_files/data/file_picker.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/panel/subtitles_page.dart';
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

class MockPlayer extends Mock implements Player {}

class FakePicker implements FilePicker {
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
    await tester.tap(find.text('SUBTITLES'));
    await tester.pumpAndSettle();
    engine.clearCalls();
  }

  PanelRow row(WidgetTester tester, String label) => tester.widget<PanelRow>(
    find.ancestor(of: find.text(label), matching: find.byType(PanelRow)),
  );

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

  testWidgets('Customize and the later rows open their pages', (tester) async {
    await pump(tester);
    for (final (tap, title) in [
      ('Customize', 'Subtitle style'),
      ('Sync subtitle to audio', 'Sync subtitle to audio'),
      ('Search online', 'Search online'),
    ]) {
      await tester.tap(find.text(tap));
      await tester.pumpAndSettle();
      expect(find.text(title), findsWidgets, reason: tap);
      expect(
        find.text('This page arrives in a later update.'),
        findsOneWidget,
        reason: tap,
      );
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Off'), findsOneWidget, reason: tap);
    }
  });

  test('shownSubtitleId', () {
    const state = PlayerState(tracks: _tracks, selectedSubtitleId: '2');
    expect(shownSubtitleId(state), '2');
    expect(shownSubtitleId(state.copyWith(subtitlesVisible: false)), isNull);
    expect(shownSubtitleId(state.copyWith(selectedSubtitleId: 'no')), isNull);
    expect(shownSubtitleId(state.copyWith(selectedSubtitleId: '9')), isNull);
  });
}
