@Tags(['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/widgets/control_bar.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

/// Loads Plus Jakarta Sans and Lucide so the golden shows real text and icons
/// instead of the test font's boxes.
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

Widget _bar(PlayerState state) => MaterialApp(
  debugShowCheckedModeBanner: false,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    backgroundColor: LumeColors.bg,
    body: Align(
      alignment: Alignment.bottomCenter,
      child: DecoratedBox(
        decoration: const BoxDecoration(gradient: LumeColors.scrimBottom),
        child: ControlBar(
          state: state,
          isFullscreen: false,
          chapters: const [Duration(minutes: 40), Duration(minutes: 95)],
          onPlayPause: () {},
          onSeek: (_) {},
          onSeekRelative: (_) {},
          onVolumeChanged: (_) {},
          onToggleMute: () {},
          onToggleFullscreen: () {},
          // As in the player: CC and gear wired, mini-player not built yet.
          onSubtitles: () {},
          onSettings: () {},
        ),
      ),
    ),
  ),
);

/// Goldens are generated on Linux only (docs/10 — Goldens):
/// `flutter test --update-goldens test/goldens`.
void main() {
  setUpAll(_loadFonts);

  testWidgets('control bar while playing', (tester) async {
    tester.view
      ..physicalSize = const Size(1280, 160)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _bar(
        const PlayerState(
          playing: true,
          position: Duration(minutes: 20, seconds: 32),
          duration: Duration(hours: 2, minutes: 36, seconds: 31),
          buffered: 0.2,
          volume: 70,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(ControlBar),
      matchesGoldenFile('control_bar_playing.png'),
    );
  });
}
