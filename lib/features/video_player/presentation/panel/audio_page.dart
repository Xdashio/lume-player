import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/application/audio_output_watcher.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/panel/panel_segmented.dart';
import 'package:lume/features/video_player/presentation/track_labels.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/audio_output.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

/// Audio delay steps on the Audio delay page, in ms.
const audioDelaySteps = [-100, -10, 10, 100];

/// `0 ms`, `+120 ms`, `-50 ms`.
String formatAudioDelay(int ms) => ms > 0 ? '+$ms ms' : '$ms ms';

/// The name to show for [output]; the probe's fallback is localized.
String outputName(AudioOutput? output, AppLocalizations l10n) =>
    output == null || output == AudioOutput.systemDefault
    ? l10n.panelSystemDefault
    : output.label;

/// Which delay the Audio delay page changes.
enum AudioDelayScope { output, video }

/// The scope chosen on the Audio delay page; starts on [AudioDelayScope.output]
/// since the output is the usual reason sound runs late (P2-05b).
final audioDelayScopeProvider =
    NotifierProvider<AudioDelayScopeNotifier, AudioDelayScope>(
      AudioDelayScopeNotifier.new,
    );

class AudioDelayScopeNotifier extends Notifier<AudioDelayScope> {
  @override
  AudioDelayScope build() => AudioDelayScope.output;

  // Riverpod's Notifier exposes state; a setter keeps call sites short.
  // ignore: use_setters_to_change_properties
  void set(AudioDelayScope scope) => state = scope;
}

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
          value: formatAudioDelay(player.outputDelayMs + player.audioDelayMs),
          chevron: true,
          onTap: () => PanelNavigator.of(context).push(audioDelayPage(l10n)),
        ),
      ],
    );
  }
}

/// The Audio delay page: This output / This video, the chosen delay in
/// large figures, ±10 and ±100 ms buttons, and Reset in the header.
PanelPage audioDelayPage(AppLocalizations l10n) => PanelPage(
  title: l10n.panelAudioDelay,
  action: const _ResetDelay(),
  builder: (_) => const AudioDelayPage(),
);

int _delayOf(PlayerState player, AudioDelayScope scope) => switch (scope) {
  AudioDelayScope.output => player.outputDelayMs,
  AudioDelayScope.video => player.audioDelayMs,
};

/// Sets the delay for [scope] to [ms] and saves it where it belongs.
Future<void> _setDelay(WidgetRef ref, AudioDelayScope scope, int ms) async {
  switch (scope) {
    case AudioDelayScope.output:
      await ref.read(audioOutputWatcherProvider.notifier).setDelay(ms);
    case AudioDelayScope.video:
      await ref.read(playerControllerProvider.notifier).setAudioDelay(ms);
      await ref.read(watchSessionProvider.notifier).rememberAudio();
  }
}

class AudioDelayPage extends ConsumerWidget {
  const AudioDelayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scope = ref.watch(audioDelayScopeProvider);
    final player = ref.watch(playerControllerProvider);
    final delay = _delayOf(player, scope);
    final total = player.outputDelayMs + player.audioDelayMs;
    final both = player.outputDelayMs != 0 && player.audioDelayMs != 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelSegmented<AudioDelayScope>(
          segments: [
            Segment(AudioDelayScope.output, l10n.panelThisOutput),
            Segment(AudioDelayScope.video, l10n.panelThisVideo),
          ],
          selected: scope,
          onChanged: ref.read(audioDelayScopeProvider.notifier).set,
        ),
        const SizedBox(height: LumeSpacing.md),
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
          switch (scope) {
            AudioDelayScope.output => outputName(player.audioOutput, l10n),
            AudioDelayScope.video => l10n.panelOnlyThisVideo,
          },
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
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
                  onPressed: () => unawaited(
                    _setDelay(
                      ref,
                      scope,
                      _delayOf(ref.read(playerControllerProvider), scope) +
                          step,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: LumeSpacing.md),
        Text(
          both
              ? l10n.panelAudioDelayTotal(formatAudioDelay(total))
              : l10n.panelAudioDelayHint,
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

/// Header action: puts the chosen delay back to 0. Disabled while it is.
class _ResetDelay extends ConsumerWidget {
  const _ResetDelay();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scope = ref.watch(audioDelayScopeProvider);
    final atZero = ref.watch(
      playerControllerProvider.select((s) => _delayOf(s, scope) == 0),
    );

    return Padding(
      padding: const EdgeInsetsDirectional.only(end: LumeSpacing.xs),
      child: TextButton(
        onPressed: atZero ? null : () => unawaited(_setDelay(ref, scope, 0)),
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
