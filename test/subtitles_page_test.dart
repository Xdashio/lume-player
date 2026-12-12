import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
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

  PlayerState read() => container.read(playerControllerProvider);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  setUp(() {
    database = AppDatabase.forTesting();
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        appDatabaseProvider.overrideWithValue(database),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
    await database.close();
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

  testWidgets('Customize and the later rows open their pages', (tester) async {
    await pump(tester);
    for (final (tap, title) in [
      ('Customize', 'Subtitle style'),
      ('Upload subtitle file', 'Upload subtitle file'),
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
