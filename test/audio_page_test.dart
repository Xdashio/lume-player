import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
import 'package:lume/features/video_player/presentation/panel/audio_page.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/audio_output.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/output_delay_store.dart';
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
  audio: [
    AudioTrack('auto', null, null),
    AudioTrack('no', null, null),
    AudioTrack('1', null, 'eng', channelscount: 2),
    AudioTrack('2', 'Commentary', 'jpn', channelscount: 2),
  ],
);

void main() {
  late FakeEngine engine;
  late ProviderContainer container;

  PlayerState read() => container.read(playerControllerProvider);
  List<String> calls() => engine.calls.map((c) => c.toString()).toList();

  late AppDatabase database;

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

  Future<void> pump(WidgetTester tester, {bool withTracks = true}) async {
    tester.view
      ..physicalSize = const Size(800, 800)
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
    if (withTracks) {
      engine
        ..emit(const EngineEvent.tracks(_tracks))
        ..emit(
          const EngineEvent.track(
            Track(
              audio: AudioTrack('1', null, null),
              subtitle: SubtitleTrack('no', null, null),
            ),
          ),
        );
    }
    await tester.pump(const Duration(milliseconds: 20));
    await tester.tap(find.text('AUDIO'));
    await tester.pumpAndSettle();
    engine.clearCalls();
  }

  PanelRow row(WidgetTester tester, String label) => tester.widget<PanelRow>(
    find.ancestor(of: find.text(label), matching: find.byType(PanelRow)),
  );

  test('formatAudioDelay', () {
    expect(formatAudioDelay(0), '0 ms');
    expect(formatAudioDelay(120), '+120 ms');
    expect(formatAudioDelay(-50), '-50 ms');
  });

  testWidgets('lists real tracks with ✓ on the one playing', (tester) async {
    await pump(tester);
    expect(find.text('Audio'), findsOneWidget);
    expect(find.text('English 2.0'), findsOneWidget);
    expect(find.text('Japanese 2.0 (Commentary)'), findsOneWidget);
    expect(find.text('Track auto'), findsNothing);
    expect(row(tester, 'English 2.0').selected, isTrue);
    expect(row(tester, 'Japanese 2.0 (Commentary)').selected, isFalse);
    expect(row(tester, 'Audio delay').value, '0 ms');
  });

  testWidgets('tapping a track switches to it live', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Japanese 2.0 (Commentary)'));
    await tester.pump();
    expect(calls(), contains('setAudioTrack([2])'));
    expect(read().selectedAudioId, '2');
    expect(row(tester, 'Japanese 2.0 (Commentary)').selected, isTrue);
    expect(row(tester, 'English 2.0').selected, isFalse);
  });

  testWidgets('says so when the file has no audio', (tester) async {
    await pump(tester, withTracks: false);
    expect(find.text('None'), findsOneWidget);
    expect(find.text('Audio delay'), findsOneWidget);
  });

  testWidgets('delay page nudges, shows the value and resets', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Audio delay'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('This video'));
    await tester.pump();
    expect(find.text('0 ms'), findsOneWidget);
    expect(find.text('Only this video'), findsOneWidget);
    final reset = find.widgetWithText(TextButton, 'Reset');
    expect(tester.widget<TextButton>(reset).onPressed, isNull);

    await tester.tap(find.text('+100'));
    await tester.pump();
    await tester.tap(find.text('+10'));
    await tester.pump();
    await tester.tap(find.text('+10'));
    await tester.pump();
    expect(read().audioDelayMs, 120);
    expect(find.text('+120 ms'), findsOneWidget);
    expect(calls().last, 'setProperty([audio-delay, 0.155])');

    await tester.tap(find.text('-100'));
    await tester.pump();
    await tester.tap(find.text('-100'));
    await tester.pump();
    expect(read().audioDelayMs, -80);
    expect(find.text('-80 ms'), findsOneWidget);

    await tester.tap(reset);
    await tester.pump();
    expect(read().audioDelayMs, 0);
    expect(calls().last, 'setProperty([audio-delay, 0.035])');
    expect(tester.widget<TextButton>(reset).onPressed, isNull);
  });

  testWidgets('This output changes and saves the output delay', (tester) async {
    await pump(tester);
    await container
        .read(playerControllerProvider.notifier)
        .setAudioOutput(const AudioOutput('bt', 'Headphones'), 0);
    await container.read(playerControllerProvider.notifier).setAudioDelay(-20);
    await tester.tap(find.text('Audio delay'));
    await tester.pumpAndSettle();
    expect(find.text('Headphones'), findsOneWidget);
    expect(find.text('0 ms'), findsOneWidget);

    await tester.runAsync(() async {
      await tester.tap(find.text('+100'));
      await tester.pump();
      await tester.tap(find.text('+100'));
      await tester.pump();
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    expect(read().outputDelayMs, 200);
    expect(read().audioDelayMs, -20);
    expect(find.text('+200 ms'), findsOneWidget);
    expect(find.text('Total +180 ms'), findsOneWidget);
    // 0.035 pipeline + 0.200 output - 0.020 video.
    expect(calls().last, 'setProperty([audio-delay, 0.215])');
    final saved = await tester.runAsync(
      () => container.read(outputDelayStoreProvider).delayFor('bt'),
    );
    expect(saved, 200);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(row(tester, 'Audio delay').value, '+180 ms');
  });
}
