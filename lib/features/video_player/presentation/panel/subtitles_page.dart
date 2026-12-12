import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart'
    show PanelComingSoon;
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/panel/subtitle_sync_page.dart';
import 'package:lume/features/video_player/presentation/track_labels.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show formatOffset;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

/// The Subtitles page (docs/07): Off, then the file's embedded and sidecar
/// tracks with ✓ on the one shown, then Upload, Sync (with the offset when
/// it isn't 0) and Search online.
/// The header's Customize opens Subtitle style.
PanelPage subtitlesPage(AppLocalizations l10n) => PanelPage(
  title: l10n.panelSubtitles,
  action: const _CustomizeAction(),
  builder: (_) => const SubtitlesPage(),
);

/// The id of the subtitle track shown now, or null for Off (hidden, none
/// picked, or mpv still choosing).
String? shownSubtitleId(PlayerState player) {
  if (!player.subtitlesVisible) return null;
  final id = player.selectedSubtitleId;
  if (int.tryParse(id ?? '') == null) return null;
  return player.tracks.subtitle.any((t) => t.id == id) ? id : null;
}

class SubtitlesPage extends ConsumerWidget {
  const SubtitlesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final navigator = PanelNavigator.of(context);
    final player = ref.watch(playerControllerProvider);
    final shown = shownSubtitleId(player);
    final tracks = [
      for (final track in player.tracks.subtitle)
        if (int.tryParse(track.id) != null) track,
    ];

    Future<void> pick(int? id) async {
      await ref.read(playerControllerProvider.notifier).selectSubtitleTrack(id);
      await ref.read(watchSessionProvider.notifier).rememberSubtitles();
    }

    void later(String title) => navigator.push(
      PanelPage(title: title, builder: (_) => const PanelComingSoon()),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelRow(
          label: l10n.panelOff,
          selected: shown == null,
          onTap: () => unawaited(pick(null)),
        ),
        for (final track in tracks)
          PanelRow(
            label: subtitleTrackLabel(track),
            selected: track.id == shown,
            onTap: () => unawaited(pick(int.parse(track.id))),
          ),
        if (tracks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: LumeSpacing.xs),
            child: Text(
              l10n.panelNoSubtitleTracks,
              style: LumeType.caption.copyWith(color: LumeColors.textTertiary),
            ),
          ),
        const Divider(
          height: LumeSpacing.lg,
          thickness: 1,
          color: LumeColors.divider,
        ),
        PanelRow(
          icon: LucideIcons.upload,
          label: l10n.panelUploadSubtitle,
          onTap: () => unawaited(pickAndLoadSubtitles(context, ref)),
        ),
        PanelRow(
          icon: LucideIcons.audioWaveform,
          label: l10n.panelSyncSubtitle,
          value: player.subDelay == 0
              ? null
              : '${formatOffset(player.subDelay)}s',
          chevron: true,
          onTap: () => navigator.push(subtitleSyncPage(l10n)),
        ),
        // Search online comes in a later task; a placeholder page until then.
        PanelRow(
          icon: LucideIcons.search,
          label: l10n.panelSearchOnline,
          chevron: true,
          onTap: () => later(l10n.panelSearchOnline),
        ),
      ],
    );
  }
}

/// Customize → Subtitle style (P3-04); a placeholder page until then.
class _CustomizeAction extends StatelessWidget {
  const _CustomizeAction();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: LumeSpacing.xs),
      child: TextButton(
        onPressed: () => PanelNavigator.of(context).push(
          PanelPage(
            title: l10n.panelSubtitleStyle,
            builder: (_) => const PanelComingSoon(),
          ),
        ),
        style: TextButton.styleFrom(
          foregroundColor: LumeColors.accentHover,
          textStyle: LumeType.caption,
          minimumSize: const Size(LumeSizes.minHit, LumeSizes.minHit),
          padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LumeRadius.sm),
          ),
        ),
        child: Text(l10n.panelCustomize),
      ),
    );
  }
}
