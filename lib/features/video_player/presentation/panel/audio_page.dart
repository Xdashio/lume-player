import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/track_labels.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Audio delay steps on the Audio delay page, in ms.
const audioDelaySteps = [-100, -10, 10, 100];

/// `0 ms`, `+120 ms`, `-50 ms`.
String formatAudioDelay(int ms) => ms > 0 ? '+$ms ms' : '$ms ms';

/// The Audio page (docs/07): the file's audio tracks with ✓ on the one
/// playing, then the Audio delay row.
PanelPage audioPage(AppLocalizations l10n) =>
    PanelPage(title: l10n.panelAudio, builder: (_) => const AudioPage());

class AudioPage extends ConsumerWidget {
  const AudioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final player = ref.watch(playerControllerProvider);
    final tracks = [
      for (final track in player.tracks.audio)
        if (int.tryParse(track.id) != null) track,
    ];

    Future<void> pick(int id) async {
      await ref.read(playerControllerProvider.notifier).selectAudioTrack(id);
      await ref.read(watchSessionProvider.notifier).rememberAudio();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (tracks.isEmpty)
          PanelRow(label: l10n.panelNoAudio)
        else
          for (final track in tracks)
            PanelRow(
              label: audioTrackLabel(track),
              selected: track.id == player.selectedAudioId,
              onTap: () => unawaited(pick(int.parse(track.id))),
            ),
        const Divider(
          height: LumeSpacing.lg,
          thickness: 1,
          color: LumeColors.divider,
        ),
        PanelRow(
          icon: LucideIcons.timer,
          label: l10n.panelAudioDelay,
          value: formatAudioDelay(player.audioDelayMs),
          chevron: true,
          onTap: () => PanelNavigator.of(context).push(audioDelayPage(l10n)),
        ),
      ],
    );
  }
}

/// The Audio delay page: the delay in large figures, ±10 and ±100 ms
/// buttons, and Reset in the header.
PanelPage audioDelayPage(AppLocalizations l10n) => PanelPage(
  title: l10n.panelAudioDelay,
  action: const _ResetDelay(),
  builder: (_) => const AudioDelayPage(),
);

class AudioDelayPage extends ConsumerWidget {
  const AudioDelayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final delay = ref.watch(
      playerControllerProvider.select((s) => s.audioDelayMs),
    );

    Future<void> nudge(int ms) async {
      await ref.read(playerControllerProvider.notifier).nudgeAudioDelay(ms);
      await ref.read(watchSessionProvider.notifier).rememberAudio();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: LumeSpacing.sm),
        Semantics(
          liveRegion: true,
          label: l10n.panelAudioDelay,
          value: formatAudioDelay(delay),
          child: ExcludeSemantics(
            child: Text(
              formatAudioDelay(delay),
              textAlign: TextAlign.center,
              style: LumeType.titleL.copyWith(
                color: LumeColors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        const SizedBox(height: LumeSpacing.xs),
        Text(
          l10n.panelAudioDelay.toUpperCase(),
          textAlign: TextAlign.center,
          style: LumeType.caption.copyWith(color: LumeColors.textSecondary),
        ),
        const SizedBox(height: LumeSpacing.lg),
        Row(
          children: [
            for (final (i, step) in audioDelaySteps.indexed) ...[
              if (i > 0) const SizedBox(width: LumeSpacing.xs),
              Expanded(
                child: _StepButton(
                  label: step > 0 ? '+$step' : '$step',
                  tooltip: l10n.panelAudioDelayStep(formatAudioDelay(step)),
                  onPressed: () => unawaited(nudge(step)),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: LumeSpacing.md),
        Text(
          l10n.panelAudioDelayHint,
          textAlign: TextAlign.center,
          style: LumeType.caption.copyWith(color: LumeColors.textTertiary),
        ),
        const SizedBox(height: LumeSpacing.sm),
      ],
    );
  }
}

/// A ±ms button: `tile` fill, radius sm, label in `body`.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.label,
    required this.tooltip,
    required this.onPressed,
  });

  final String label;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: LumeColors.tile,
        borderRadius: BorderRadius.circular(LumeRadius.sm),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          hoverColor: LumeColors.tileHover,
          splashFactory: NoSplash.splashFactory,
          child: SizedBox(
            height: LumeSizes.minHit,
            child: Center(
              child: Text(
                label,
                style: LumeType.body.copyWith(
                  color: LumeColors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Header action: puts the audio delay back to 0. Disabled while it is.
class _ResetDelay extends ConsumerWidget {
  const _ResetDelay();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final atZero = ref.watch(
      playerControllerProvider.select((s) => s.audioDelayMs == 0),
    );
    Future<void> reset() async {
      await ref.read(playerControllerProvider.notifier).setAudioDelay(0);
      await ref.read(watchSessionProvider.notifier).rememberAudio();
    }

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: LumeSpacing.xs),
      child: TextButton(
        onPressed: atZero ? null : () => unawaited(reset()),
        style: TextButton.styleFrom(
          foregroundColor: LumeColors.accentHover,
          disabledForegroundColor: LumeColors.textTertiary,
          textStyle: LumeType.caption,
          minimumSize: const Size(LumeSizes.minHit, LumeSizes.minHit),
          padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LumeRadius.sm),
          ),
        ),
        child: Text(l10n.panelReset),
      ),
    );
  }
}
