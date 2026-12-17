import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/equalizer/application/eq_controller.dart';
import 'package:lume/features/equalizer/presentation/equalizer_dialog.dart';
import 'package:lume/features/video_player/application/sleep_timer.dart';
import 'package:lume/features/video_player/presentation/panel/audio_page.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/panel/panel_tile.dart';
import 'package:lume/features/video_player/presentation/panel/panel_toggle.dart';
import 'package:lume/features/video_player/presentation/panel/playback_page.dart';
import 'package:lume/features/video_player/presentation/panel/sleep_timer_page.dart';
import 'package:lume/features/video_player/presentation/panel/subtitles_page.dart';
import 'package:lume/features/video_player/presentation/track_labels.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show formatSpeed;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart' show ZoomMode;
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

/// The panel's first page (docs/07 — Panel pages → Home): four tiles with
/// live values, then Sleep timer, Enable subtitles, Playback settings and
/// Subtitle settings. Pages not built yet open a placeholder.
PanelPage panelHomePage() => PanelPage(builder: (_) => const PanelHome());

class PanelHome extends ConsumerWidget {
  const PanelHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final navigator = PanelNavigator.of(context);
    final player = ref.watch(playerControllerProvider);

    void open(String title) => navigator.push(
      PanelPage(title: title, builder: (_) => const PanelComingSoon()),
    );
    void openPlayback() => navigator.push(playbackPage(l10n));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: LumeSpacing.sm,
          runSpacing: LumeSpacing.sm,
          children: [
            PanelTile(
              icon: LucideIcons.captions,
              label: l10n.panelSubtitles,
              value: subtitleTileValue(player) ?? l10n.panelOff,
              onTap: () => navigator.push(subtitlesPage(l10n)),
            ),
            PanelTile(
              icon: LucideIcons.audioLines,
              label: l10n.panelAudio,
              value: audioTileValue(player) ?? l10n.panelNoAudio,
              onTap: () => navigator.push(audioPage(l10n)),
            ),
            PanelTile(
              icon: LucideIcons.gauge,
              label: l10n.panelSpeed,
              value: l10n.panelSpeedValue(formatSpeed(player.speed)),
              onTap: openPlayback,
            ),
            PanelTile(
              icon: LucideIcons.scan,
              label: l10n.panelZoom,
              value: switch (player.zoom) {
                ZoomMode.original => l10n.panelZoomOriginal,
                ZoomMode.fill => l10n.panelZoomFill,
                ZoomMode.stretch => l10n.panelZoomStretch,
              },
              onTap: openPlayback,
            ),
          ],
        ),
        const SizedBox(height: LumeSpacing.sm),
        PanelRow(
          icon: LucideIcons.moon,
          label: l10n.panelSleepTimer,
          value:
              sleepTimerValue(ref.watch(sleepTimerProvider), l10n) ??
              l10n.panelOff,
          chevron: true,
          onTap: () => navigator.push(sleepTimerPage(l10n)),
        ),
        PanelRow(
          icon: LucideIcons.slidersVertical,
          label: l10n.panelEqualizer,
          value: ref.watch(eqControllerProvider.select((e) => e.enabled))
              ? l10n.panelOn
              : l10n.panelOff,
          chevron: true,
          onTap: () => unawaited(showEqualizerDialog(context)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: LumeSpacing.xs),
          child: ColoredBox(
            color: context.lume.divider,
            child: const SizedBox(height: 1),
          ),
        ),
        PanelRow(
          icon: LucideIcons.captions,
          label: l10n.panelEnableSubtitles,
          trailing: PanelToggle(
            value: player.subtitlesVisible,
            semanticLabel: l10n.panelEnableSubtitles,
            onChanged: (_) =>
                ref.read(playerControllerProvider.notifier).toggleSubtitles(),
          ),
          onTap: () =>
              ref.read(playerControllerProvider.notifier).toggleSubtitles(),
        ),
        PanelRow(
          icon: LucideIcons.timer,
          label: l10n.panelPlaybackSettings,
          chevron: true,
          onTap: openPlayback,
        ),
        PanelRow(
          icon: LucideIcons.type,
          label: l10n.panelSubtitleSettings,
          chevron: true,
          onTap: () => open(l10n.panelSubtitleSettings),
        ),
      ],
    );
  }
}

/// The Subtitles tile's value: the shown track's short label, or null when
/// subtitles are hidden or no track is picked ("Off").
String? subtitleTileValue(PlayerState player) {
  final id = shownSubtitleId(player);
  final track = player.tracks.subtitle.where((t) => t.id == id).firstOrNull;
  return track == null ? null : subtitleTrackShortLabel(track);
}

/// The Audio tile's value: the playing track's short label, or null for none.
String? audioTileValue(PlayerState player) {
  final id = player.selectedAudioId;
  final track = player.tracks.audio.where((t) => t.id == id).firstOrNull;
  if (track == null || id == 'no' || id == 'auto') return null;
  return audioTrackShortLabel(track);
}

/// Placeholder body for a page a later prompt builds.
class PanelComingSoon extends StatelessWidget {
  const PanelComingSoon({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: LumeSpacing.sm),
      child: Text(
        AppLocalizations.of(context).panelComingSoon,
        style: LumeType.body.copyWith(color: context.lume.textSecondary),
      ),
    );
  }
}
