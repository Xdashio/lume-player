import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_step_button.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show formatOffset;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:material_ui/material_ui.dart';

/// Offset steps on the Sync page, in seconds (docs/07: −1s · −0.1 · +0.1 ·
/// +1s), the same steps as Shift+Z, Z, X and Shift+X.
const subtitleOffsetSteps = [-1.0, -0.1, 0.1, 1.0];

/// `-1s`, `-0.1`, `+0.1`, `+1s`: a step's button label.
String formatOffsetStep(double step) {
  final sign = step > 0 ? '+' : '-';
  final size = step.abs();
  return size >= 1 ? '$sign${size.toStringAsFixed(0)}s' : '$sign$size';
}

/// Sets the subtitle offset to [seconds] and saves it for this video.
Future<void> _setOffset(WidgetRef ref, double seconds) async {
  await ref.read(playerControllerProvider.notifier).setSubtitleDelay(seconds);
  await ref.read(watchSessionProvider.notifier).rememberSubtitleDelay();
}

Future<void> _nudge(WidgetRef ref, double step) async {
  await ref.read(playerControllerProvider.notifier).nudgeSubtitleDelay(step);
  await ref.read(watchSessionProvider.notifier).rememberSubtitleDelay();
}

/// Subtitles → Sync subtitle to audio (docs/07), the manual part: the
/// offset in large figures, −1s/−0.1/+0.1/+1s, Reset in the header.
/// Start sync (automatic sync, alass) is shown but does nothing yet.
PanelPage subtitleSyncPage(AppLocalizations l10n) => PanelPage(
  title: l10n.panelSyncToAudio,
  action: const _ResetOffset(),
  builder: (_) => const SubtitleSyncPage(),
);

class SubtitleSyncPage extends ConsumerWidget {
  const SubtitleSyncPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final offset = ref.watch(
      playerControllerProvider.select((s) => s.subDelay),
    );
    final text = '${formatOffset(offset)}s';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: LumeSpacing.xs),
        const Icon(
          LucideIcons.audioWaveform,
          size: LumeSizes.controlIcon,
          color: LumeColors.accentHover,
        ),
        const SizedBox(height: LumeSpacing.sm),
        Text(
          l10n.panelSyncIntro,
          textAlign: TextAlign.center,
          style: LumeType.caption.copyWith(color: LumeColors.textSecondary),
        ),
        const SizedBox(height: LumeSpacing.lg),
        Semantics(
          liveRegion: true,
          label: l10n.panelSubtitleOffset,
          value: text,
          child: ExcludeSemantics(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: LumeType.titleL.copyWith(
                color: LumeColors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        const SizedBox(height: LumeSpacing.xs),
        ExcludeSemantics(
          child: Text(
            l10n.panelSubtitleOffset.toUpperCase(),
            textAlign: TextAlign.center,
            style: LumeType.caption.copyWith(
              color: LumeColors.textTertiary,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(height: LumeSpacing.lg),
        Row(
          children: [
            for (final (i, step) in subtitleOffsetSteps.indexed) ...[
              if (i > 0) const SizedBox(width: LumeSpacing.xs),
              Expanded(
                child: PanelStepButton(
                  label: formatOffsetStep(step),
                  tooltip: l10n.panelSubtitleOffsetStep(formatOffset(step)),
                  onPressed: () => unawaited(_nudge(ref, step)),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: LumeSpacing.md),
        // Automatic sync (alass, docs/05) comes later; the button shows
        // where it goes and does nothing yet.
        Tooltip(
          message: l10n.panelStartSyncLater,
          child: SizedBox(
            height: LumeSizes.minHit,
            child: FilledButton(
              onPressed: null,
              style: FilledButton.styleFrom(
                disabledBackgroundColor: LumeColors.accentMuted,
                disabledForegroundColor: LumeColors.textSecondary,
                textStyle: LumeType.bodyStrong,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(LumeRadius.sm),
                ),
              ),
              child: Text(l10n.panelStartSync),
            ),
          ),
        ),
        const SizedBox(height: LumeSpacing.sm),
        Text(
          l10n.panelSyncKeysHint,
          textAlign: TextAlign.center,
          style: LumeType.caption.copyWith(color: LumeColors.textTertiary),
        ),
        const SizedBox(height: LumeSpacing.sm),
      ],
    );
  }
}

/// Header action: puts the offset back to 0. Disabled while it is.
class _ResetOffset extends ConsumerWidget {
  const _ResetOffset();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final atZero = ref.watch(
      playerControllerProvider.select((s) => s.subDelay == 0),
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: LumeSpacing.xs),
      child: TextButton(
        onPressed: atZero ? null : () => unawaited(_setOffset(ref, 0)),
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
