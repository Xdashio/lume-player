@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
import 'package:lume/features/video_player/application/subtitle_style.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_header.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/panel/panel_segmented.dart';
import 'package:lume/features/video_player/presentation/panel/panel_slider.dart';
import 'package:lume/features/video_player/presentation/panel/panel_tile.dart';
import 'package:lume/features/video_player/presentation/panel/panel_toggle.dart';
import 'package:lume/features/video_player/presentation/panel/subtitle_style_page.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:lume/services/video_colors.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

import '../support/fake_os_client.dart';

class _MockPlayer extends Mock implements Player {}

/// Loads Plus Jakarta Sans and Lucide so the goldens show real text and icons.
Future<void> _loadFonts() async {
  final inter = FontLoader(LumeType.fontFamily);
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    inter.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
  }
  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(
      rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
    );
  await Future.wait([inter.load(), lucide.load()]);
}

/// Width inside the panel: 274 minus 20 padding each side.
const _inner = LumeSizes.panelWidth - 2 * LumeSpacing.xl;

Widget _frame(Widget child) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: ThemeData(fontFamily: LumeType.fontFamily),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    backgroundColor: LumeColors.bg,
    body: Center(
      child: RepaintBoundary(
        key: const ValueKey('golden'),
        child: ColoredBox(
          color: LumeColors.panel,
          child: Padding(
            padding: const EdgeInsets.all(LumeSpacing.xl),
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
      ),
    ),
  ),
);

Future<void> _golden(WidgetTester tester, Widget child, String name) async {
  tester.view
    ..physicalSize = const Size(600, 600)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_frame(child));
  await tester.pumpAndSettle();
  await expectLater(
    find.byKey(const ValueKey('golden')),
    matchesGoldenFile('panel/$name.png'),
  );
}

/// Goldens are generated on Linux only (docs/10 — Goldens):
/// `flutter test --update-goldens test/goldens`.
void main() {
  setUpAll(_loadFonts);

  testWidgets('tiles', (tester) async {
    await _golden(
      tester,
      const SizedBox(
        width: _inner,
        child: Wrap(
          spacing: LumeSpacing.sm,
          runSpacing: LumeSpacing.sm,
          children: [
            PanelTile(
              icon: LucideIcons.captions,
              label: 'Subtitles',
              value: 'English',
            ),
            PanelTile(
              icon: LucideIcons.audioLines,
              label: 'Audio',
              value: 'English 7.1',
            ),
            PanelTile(icon: LucideIcons.gauge, label: 'Speed', value: '1x'),
            PanelTile(icon: LucideIcons.scan, label: 'Zoom', value: 'Original'),
          ],
        ),
      ),
      'tiles',
    );
  });

  testWidgets('rows', (tester) async {
    await _golden(
      tester,
      SizedBox(
        width: _inner,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PanelRow(
              icon: LucideIcons.moon,
              label: 'Sleep timer',
              value: 'Off',
              chevron: true,
            ),
            PanelRow(
              icon: LucideIcons.captions,
              label: 'Enable subtitles',
              trailing: PanelToggle(
                value: true,
                onChanged: (_) {},
                semanticLabel: 'Enable subtitles',
              ),
            ),
            const PanelRow(label: 'English', selected: true),
          ],
        ),
      ),
      'rows',
    );
  });

  testWidgets('toggles', (tester) async {
    await _golden(
      tester,
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PanelToggle(value: true, onChanged: (_) {}, semanticLabel: 'On'),
          const SizedBox(width: LumeSpacing.lg),
          PanelToggle(value: false, onChanged: (_) {}, semanticLabel: 'Off'),
        ],
      ),
      'toggles',
    );
  });

  testWidgets('segmented control', (tester) async {
    await _golden(
      tester,
      SizedBox(
        width: _inner,
        child: PanelSegmented<double>(
          segments: const [
            Segment(0.5, '0.5x'),
            Segment(1, '1x'),
            Segment(1.5, '1.5x'),
            Segment(2, '2x'),
          ],
          selected: 1,
          onChanged: (_) {},
        ),
      ),
      'segmented',
    );
  });

  testWidgets('sliders', (tester) async {
    await _golden(
      tester,
      SizedBox(
        width: _inner,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PanelSlider(
              label: 'Volume boost',
              value: 0,
              min: 0,
              max: 100,
              defaultValue: 0,
              format: (v) => '${v.round()}%',
              onChanged: (_) {},
            ),
            const SizedBox(height: LumeSpacing.md),
            PanelSlider(
              label: 'Audio delay',
              value: 0.3,
              min: -2,
              max: 2,
              defaultValue: 0,
              format: (v) => '${v.toStringAsFixed(1)}s',
              onChanged: (_) {},
            ),
          ],
        ),
      ),
      'sliders',
    );
  });

  testWidgets('header', (tester) async {
    await _golden(
      tester,
      SizedBox(
        width: _inner,
        child: PanelHeader(
          title: 'Subtitles',
          onBack: () {},
          action: TextButton(onPressed: () {}, child: const Text('Customize')),
        ),
      ),
      'header',
    );
  });

  testWidgets('floating panel home and sub-page', (tester) async {
    tester.view
      ..physicalSize = const Size(600, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final player = _MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    final engine = FakeEngine(player: player);
    final container = ProviderContainer(
      overrides: [playerEngineProvider.overrideWithValue(engine)],
    );
    addTearDown(() async {
      container.dispose();
      await engine.dispose();
    });
    // Tracks like docs/07's example: English subtitles, English 7.1 audio.
    container.read(playerControllerProvider);
    engine
      ..emit(
        const EngineEvent.tracks(
          Tracks(
            audio: [
              AudioTrack('1', null, 'eng', channels: '7.1', channelscount: 8),
            ],
            subtitle: [SubtitleTrack('1', null, 'eng')],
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
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            backgroundColor: LumeColors.bg,
            body: Center(
              child: RepaintBoundary(
                key: const ValueKey('golden'),
                child: ColoredBox(
                  color: LumeColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(LumeSpacing.xxxl),
                    child: FloatingPanel(
                      home: panelHomePage(),
                      semanticLabel: 'Player settings',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('panel/floating_panel_home.png'),
    );
    await tester.tap(find.text('Playback settings'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('panel/playback_page.png'),
    );
    await container
        .read(playerControllerProvider.notifier)
        .setColors(const VideoColors(brightness: 20, hue: 90));
    // Taller window so the whole colors page fits without scrolling.
    tester.view.physicalSize = const Size(600, 760);
    await tester.tap(find.text('Modify colors'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('panel/colors_page.png'),
    );
  });

  testWidgets('audio page and audio delay page', (tester) async {
    tester.view
      ..physicalSize = const Size(600, 600)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final player = _MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    final engine = FakeEngine(player: player);
    final container = ProviderContainer(
      overrides: [playerEngineProvider.overrideWithValue(engine)],
    );
    addTearDown(() async {
      container.dispose();
      await engine.dispose();
    });
    container.read(playerControllerProvider);
    engine
      ..emit(
        const EngineEvent.tracks(
          Tracks(
            audio: [
              AudioTrack('auto', null, null),
              AudioTrack('no', null, null),
              AudioTrack('1', null, 'eng', channelscount: 2),
              AudioTrack('2', 'Commentary', 'jpn', channelscount: 2),
            ],
          ),
        ),
      )
      ..emit(
        const EngineEvent.track(
          Track(
            audio: AudioTrack('2', null, null),
            subtitle: SubtitleTrack('no', null, null),
          ),
        ),
      );
    await container.read(playerControllerProvider.notifier).setAudioDelay(120);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            backgroundColor: LumeColors.bg,
            body: Center(
              child: RepaintBoundary(
                key: const ValueKey('golden'),
                child: ColoredBox(
                  color: LumeColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(LumeSpacing.xxxl),
                    child: FloatingPanel(
                      home: panelHomePage(),
                      semanticLabel: 'Player settings',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Audio'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('panel/audio_page.png'),
    );
    await tester.tap(find.text('Audio delay'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('panel/audio_delay_page.png'),
    );
  });

  testWidgets('sleep timer page', (tester) async {
    tester.view
      ..physicalSize = const Size(600, 640)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final player = _MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    final engine = FakeEngine(player: player);
    final container = ProviderContainer(
      overrides: [playerEngineProvider.overrideWithValue(engine)],
    );
    addTearDown(() async {
      container.dispose();
      await engine.dispose();
    });
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            backgroundColor: LumeColors.bg,
            body: Center(
              child: RepaintBoundary(
                key: const ValueKey('golden'),
                child: ColoredBox(
                  color: LumeColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(LumeSpacing.xxxl),
                    child: FloatingPanel(
                      home: panelHomePage(),
                      semanticLabel: 'Player settings',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sleep timer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30 min'));
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('panel/sleep_timer_page.png'),
    );
    await tester.tap(find.text('Off'));
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('subtitles page', (tester) async {
    tester.view
      ..physicalSize = const Size(600, 860)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final player = _MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    final engine = FakeEngine(player: player);
    final database = AppDatabase.forTesting();
    final container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        appDatabaseProvider.overrideWithValue(database),
        ...onlineOverrides(
          FakeOsClient()
            ..byHash = Result.success(
              OsSearchPage(
                results: [
                  sub(1, 'en', hash: true, downloads: 900),
                  sub(2, 'en', downloads: 400),
                  sub(3, 'en', downloads: 120),
                  sub(4, 'fr', downloads: 80),
                  sub(5, 'fr', downloads: 20),
                  sub(6, 'es', downloads: 60),
                ],
              ),
            ),
          Directory.systemTemp,
        ),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await engine.dispose();
      await database.close();
    });
    container
      ..read(playerControllerProvider)
      // The app starts the watch session before anything plays.
      ..read(watchSessionProvider);
    engine
      ..emit(EngineEvent.playlist(Playlist([Media('/v/Big.Buck.Bunny.mkv')])))
      ..emit(
        const EngineEvent.tracks(
          Tracks(
            subtitle: [
              SubtitleTrack('auto', null, null),
              SubtitleTrack('no', null, null),
              SubtitleTrack('1', 'SDH', 'eng'),
              SubtitleTrack('2', null, 'jpn'),
              SubtitleTrack('3', 'movie.fr.srt', 'fre', uri: true),
            ],
          ),
        ),
      )
      ..emit(
        const EngineEvent.track(
          Track(
            audio: AudioTrack('no', null, null),
            subtitle: SubtitleTrack('1', null, null),
          ),
        ),
      );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            backgroundColor: LumeColors.bg,
            body: Center(
              child: RepaintBoundary(
                key: const ValueKey('golden'),
                child: ColoredBox(
                  color: LumeColors.surface,
                  child: Padding(
                    padding: const EdgeInsets.all(LumeSpacing.xxxl),
                    child: FloatingPanel(
                      home: panelHomePage(),
                      semanticLabel: 'Player settings',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subtitles'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('panel/subtitles_page.png'),
    );
    await tester.tap(find.text('Sync subtitle to audio'));
    await tester.pumpAndSettle();
    await container
        .read(playerControllerProvider.notifier)
        .setSubtitleDelay(1.2);
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('panel/subtitle_sync_page.png'),
    );
  });

  testWidgets('subtitle style page', (tester) async {
    tester.view
      ..physicalSize = const Size(600, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final player = _MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    final engine = FakeEngine(player: player);
    final database = AppDatabase.forTesting();
    final container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        appDatabaseProvider.overrideWithValue(database),
      ],
    );
    addTearDown(() async {
      container.dispose();
      await engine.dispose();
      await database.close();
    });
    container
        .read(subtitleStyleControllerProvider.notifier)
        .update(
          const SubtitleStyleSetting(size: 52, color: '#FFE14D', border: 1.5),
        );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            backgroundColor: LumeColors.bg,
            body: Center(
              child: RepaintBoundary(
                key: const ValueKey('golden'),
                child: ColoredBox(
                  color: LumeColors.bg,
                  child: Padding(
                    padding: const EdgeInsets.all(LumeSpacing.xxxl),
                    child: FloatingPanel(
                      home: subtitleStylePage(
                        lookupAppLocalizations(const Locale('en')),
                      ),
                      semanticLabel: 'Player settings',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(const ValueKey('golden')),
      matchesGoldenFile('panel/subtitle_style_page.png'),
    );
  });
}
