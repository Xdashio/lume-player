import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/equalizer/presentation/equalizer_dialog.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/panel/panel_toggle.dart';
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

const _tracks = Tracks(
  audio: [
    AudioTrack('auto', null, null),
    AudioTrack('no', null, null),
    AudioTrack('1', null, 'eng', channels: '7.1', channelscount: 8),
    AudioTrack('2', 'Commentary', 'jpn', channelscount: 2),
  ],
  subtitle: [
    SubtitleTrack('auto', null, null),
    SubtitleTrack('no', null, null),
    SubtitleTrack('1', null, 'eng'),
    SubtitleTrack('2', 'SDH', 'eng'),
  ],
);

void main() {
  late FakeEngine engine;
  late ProviderContainer container;

  PlayerState read() => container.read(playerControllerProvider);

  setUp(() {
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    container = ProviderContainer(
      overrides: [playerEngineProvider.overrideWithValue(engine)],
    );
  });

  tearDown(() async {
    container.dispose();
    await engine.dispose();
  });

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 700);
    tester.view.devicePixelRatio = 1;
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
    await tester.pump();
  }

  Future<void> selectTracks(
    WidgetTester tester, {
    String audio = '1',
    String subtitle = '2',
  }) async {
    engine
      ..emit(const EngineEvent.tracks(_tracks))
      ..emit(
        EngineEvent.track(
          Track(
            audio: AudioTrack(audio, null, null),
            subtitle: SubtitleTrack(subtitle, null, null),
          ),
        ),
      );
    await tester.pump(const Duration(milliseconds: 20));
  }

  testWidgets('tiles and rows in order, with defaults', (tester) async {
    await pump(tester);
    for (final text in [
      'SUBTITLES',
      'AUDIO',
      'SPEED',
      'ZOOM',
      'Sleep timer',
      'Equalizer',
      'Enable subtitles',
      'Playback settings',
      'Subtitle settings',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    // No tracks yet: subtitles off, no audio, normal speed, original zoom;
    // sleep timer and equalizer off.
    expect(find.text('Off'), findsNWidgets(3));
    expect(find.text('None'), findsOneWidget);
    expect(find.text('1x'), findsOneWidget);
    expect(find.text('Original'), findsOneWidget);
  });

  testWidgets('tiles show the live track labels and speed', (tester) async {
    await pump(tester);
    await selectTracks(tester);
    engine.emit(const EngineEvent.rate(1.5));
    await tester.pump(const Duration(milliseconds: 20));

    expect(find.text('English'), findsOneWidget);
    expect(find.text('English 7.1'), findsOneWidget);
    expect(find.text('1.5x'), findsOneWidget);

    await selectTracks(tester, audio: '2', subtitle: 'no');
    expect(find.text('Japanese 2.0'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(3));
  });

  testWidgets('Enable subtitles switch hides and shows them', (tester) async {
    await pump(tester);
    await selectTracks(tester);
    final toggle = find.byType(PanelToggle);
    expect(tester.widget<PanelToggle>(toggle).value, isTrue);

    await tester.tap(toggle);
    await tester.pump();
    expect(read().subtitlesVisible, isFalse);
    expect(tester.widget<PanelToggle>(toggle).value, isFalse);
    // Hidden subtitles read as Off on the tile.
    expect(find.text('English'), findsNothing);

    await tester.tap(find.text('Enable subtitles'));
    await tester.pump();
    expect(read().subtitlesVisible, isTrue);
    expect(find.text('English'), findsOneWidget);
  });

  testWidgets('the Equalizer row opens the equalizer', (tester) async {
    await pump(tester);
    await tester.tap(find.text('Equalizer'));
    await tester.pumpAndSettle();
    expect(find.byType(EqualizerDialog), findsOneWidget);
  });

  testWidgets('tiles and rows open their pages', (tester) async {
    await pump(tester);
    final cases = {
      'SUBTITLES': 'Subtitles',
      'AUDIO': 'Audio',
      'SPEED': 'Playback settings',
      'ZOOM': 'Playback settings',
      'Sleep timer': 'Sleep timer',
      'Playback settings': 'Playback settings',
      'Subtitle settings': 'Subtitle settings',
    };
    for (final MapEntry(key: tap, value: title) in cases.entries) {
      await tester.tap(find.text(tap));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Back'), findsOneWidget, reason: tap);
      expect(find.text(title), findsWidgets, reason: tap);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('SUBTITLES'), findsOneWidget, reason: tap);
    }
  });

  testWidgets('every panel control is labelled and its text clears 4.5:1 '
      '(P8-04)', (tester) async {
    final semantics = tester.ensureSemantics();
    await pump(tester);
    await selectTracks(tester);
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(textContrastGuideline));
    semantics.dispose();
  });
}
