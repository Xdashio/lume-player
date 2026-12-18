import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/application/subtitle_sync.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_step_button.dart';
import 'package:lume/features/video_player/presentation/sync_report_text.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show formatOffset;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/sync_service.dart';
import 'package:material_ui/material_ui.dart';

/// Offset steps on the Sync page, in seconds (docs/07: −1s · −0.1 · +0.1 ·
/// +1s), the same steps as Shift+Z, Z, X and Shift+X.
const subtitleOffsetSteps = [-1.0, -0.1, 0.1, 1.0];

/// `-1.0s`, `-0.1s`, `+0.1s`, `+1.0s`: a step's button label, in the same
/// units and figures as the offset above the buttons (UX-12).
String formatOffsetStep(double step) {
  final sign = step > 0 ? '+' : '-';
  return '$sign${step.abs().toStringAsFixed(1)}s';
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

/// Line heard now: the line on screen, or else the next one, starts now.
Future<void> _lineHeardNow(WidgetRef ref) async {
  await ref.read(playerControllerProvider.notifier).lineHeardNow();
  await ref.read(watchSessionProvider.notifier).rememberSubtitleDelay();
}

/// Subtitles → Sync subtitle to audio (docs/07), the manual part: the
/// offset in large figures, −1.0s/−0.1s/+0.1s/+1.0s, Line heard now,
/// Reset in the header.
/// Start sync (quick) and Deep sync line subtitles up automatically
/// (alass, P4-06); a spinner with Cancel shows while one runs.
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
        Icon(
          LumeIcons.audioWaveform,
          size: LumeSizes.controlIcon,
          color: context.lume.accentHover,
        ),
        const SizedBox(height: LumeSpacing.sm),
        Text(
          l10n.panelSyncIntro,
          textAlign: TextAlign.center,
          style: LumeType.caption.copyWith(color: context.lume.textSecondary),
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
                color: context.lume.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
        const SizedBox(height: LumeSpacing.xs),
        ExcludeSemantics(
          child: Text(
            l10n.panelSubtitleOffset,
            textAlign: TextAlign.center,
            style: LumeType.caption.copyWith(color: context.lume.textTertiary),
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
        const SizedBox(height: LumeSpacing.xs),
        PanelStepButton(
          key: const ValueKey('sync-heard-now'),
          label: l10n.panelLineHeardNow,
          tooltip: l10n.panelLineHeardNowTooltip,
          onPressed: () => unawaited(_lineHeardNow(ref)),
        ),
        const SizedBox(height: LumeSpacing.md),
        const _AutoSync(),
        const SizedBox(height: LumeSpacing.sm),
        Text(
          l10n.panelSyncKeysHint,
          textAlign: TextAlign.center,
          style: LumeType.caption.copyWith(color: context.lume.textTertiary),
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
          foregroundColor: context.lume.textPrimary,
          disabledForegroundColor: context.lume.textTertiary,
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

/// Start sync, the Deep sync link, and while one runs a spinner with
/// Cancel (docs/07 — idle → running → done / failed).
class _AutoSync extends ConsumerWidget {
  const _AutoSync();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final running = ref.watch(subtitleSyncProvider.select((s) => s.running));
    final progress = ref.watch(subtitleSyncProvider.select((s) => s.progress));
    final sync = ref.read(subtitleSyncProvider.notifier);

    if (running != null) {
      return SizedBox(
        key: const ValueKey('sync-running'),
        height: LumeSizes.minHit + LumeSpacing.xs + LumeSizes.minHit,
        child: Row(
          children: [
            SizedBox.square(
              dimension: LumeSizes.panelRowIcon,
              // A faint full ring under the arc, so it reads as a circle
              // centred on the text whatever the arc's angle (a short arc
              // alone looks like a mark above the line). During a Quick
              // sync the ring fills with the read progress and then stays
              // full instead of spinning: a spinner redraws the window over
              // the video every frame, and on a 2-core laptop that slowed
              // the read of a 45 min film from ~50 s to 4-8 min.
              child: CircularProgressIndicator(
                value: syncRingValue(running, progress),
                strokeWidth: 2,
                color: context.lume.accentHover,
                backgroundColor: context.lume.divider,
              ),
            ),
            const SizedBox(width: LumeSpacing.md),
            Expanded(
              child: Semantics(
                liveRegion: true,
                child: Text(
                  running == SyncMode.deep
                      ? l10n.panelDeepSyncing
                      : _stageText(l10n, progress),
                  style: LumeType.body.copyWith(
                    color: context.lume.textPrimary,
                  ),
                ),
              ),
            ),
            TextButton(
              key: const ValueKey('sync-cancel'),
              onPressed: sync.cancel,
              style: _linkStyle(context),
              child: Text(l10n.panelSyncCancel),
            ),
          ],
        ),
      );
    }

    final report = ref.watch(subtitleSyncProvider.select((s) => s.report));
    final media = ref.watch(playerControllerProvider.select((s) => s.media));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // How the last sync of this video ended, beside the 0.0s offset it
        // leaves (the synced file carries the fix, not the offset).
        if (report != null && report.media == media) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              syncReportText(l10n, report),
              key: const ValueKey('sync-result'),
              textAlign: TextAlign.center,
              style: LumeType.caption.copyWith(
                color: report.succeeded
                    ? context.lume.textSecondary
                    : context.lume.danger,
              ),
            ),
          ),
          const SizedBox(height: LumeSpacing.sm),
        ],
        SizedBox(
          height: LumeSizes.minHit,
          child: FilledButton(
            key: const ValueKey('sync-start'),
            onPressed: () => unawaited(sync.start(SyncMode.quick)),
            style: FilledButton.styleFrom(
              backgroundColor: context.lume.textPrimary,
              foregroundColor: context.lume.surface,
              textStyle: LumeType.bodyStrong,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(LumeRadius.sm),
              ),
            ),
            child: Text(l10n.panelStartSync),
          ),
        ),
        const SizedBox(height: LumeSpacing.xs),
        // Deep sync says what it is for in a line of its own, not only in
        // a tooltip (UX-12).
        Center(
          child: TextButton(
            key: const ValueKey('sync-deep'),
            onPressed: () => unawaited(sync.start(SyncMode.deep)),
            style: _linkStyle(context),
            child: Text(l10n.panelDeepSync),
          ),
        ),
        Text(
          l10n.panelDeepSyncTooltip,
          key: const ValueKey('sync-deep-hint'),
          textAlign: TextAlign.center,
          style: LumeType.caption.copyWith(color: context.lume.textTertiary),
        ),
      ],
    );
  }

  /// The quick sync's spinner text: what it is doing and, while it reads
  /// the sound, how far it has got.
  static String _stageText(AppLocalizations l10n, SyncProgress? progress) =>
      switch (progress) {
        SyncProgress(stage: SyncStage.reading, :final fraction?) =>
          l10n.panelSyncReading((fraction * 100).floor()),
        SyncProgress(stage: SyncStage.matching) => l10n.panelSyncMatching,
        _ => l10n.panelSyncing,
      };

  static ButtonStyle _linkStyle(BuildContext context) => TextButton.styleFrom(
    foregroundColor: context.lume.textPrimary,
    textStyle: LumeType.caption,
    minimumSize: const Size(LumeSizes.minHit, LumeSizes.minHit),
    padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(LumeRadius.sm),
    ),
  );
}

/// The sync ring's value during a Quick sync: how much of the sound it has
/// read while it reads, full while it matches, so neither step redraws the
/// window every frame. Null, a spinner, for the short steps before them and
/// for Deep sync (docs/07 — Sync to audio).
double? syncRingValue(SyncMode? running, SyncProgress? progress) => switch ((
  running,
  progress,
)) {
  (SyncMode.quick, SyncProgress(stage: SyncStage.reading, :final fraction?)) =>
    fraction,
  (SyncMode.quick, SyncProgress(stage: SyncStage.matching)) => 1,
  _ => null,
};
