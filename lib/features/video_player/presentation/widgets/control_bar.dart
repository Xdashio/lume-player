import 'package:flutter/gestures.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/features/video_player/presentation/widgets/control_button.dart';
import 'package:lume/features/video_player/presentation/widgets/seek_bar.dart';
import 'package:lume/features/video_player/presentation/widgets/volume_button.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom control bar of the video player (docs/06 — Control bar).
///
/// Seek bar on top, then:
/// - left: Play · −10 · +10 · Volume (hover expands slider) · time `mono`
/// - right: Mini-player · Subtitles (CC) · Settings (gear) · Fullscreen
///
/// Pure widget: it shows [state] and reports taps through callbacks, so the
/// screen wires it to PlayerController and tests can pump it directly.
/// A button whose callback is null is hidden, not shown dead (docs/06,
/// P8-08): the mini-player button appears once P8-01 wires it.
class ControlBar extends StatelessWidget {
  const ControlBar({
    required this.state,
    required this.isFullscreen,
    required this.onPlayPause,
    required this.onSeek,
    required this.onSeekRelative,
    required this.onVolumeChanged,
    required this.onToggleMute,
    required this.onToggleFullscreen,
    this.onMiniPlayer,
    this.onPrevious,
    this.onNext,
    this.onSubtitles,
    this.onSettings,
    this.subtitlesActive = false,
    this.settingsActive = false,
    this.chapters = const [],
    super.key,
  });

  final PlayerState state;
  final bool isFullscreen;
  final VoidCallback onPlayPause;
  final ValueChanged<Duration> onSeek;

  /// Seconds to seek by: −10 or +10 from the buttons.
  final ValueChanged<int> onSeekRelative;

  /// Volume 0–100.
  final ValueChanged<double> onVolumeChanged;
  final VoidCallback onToggleMute;
  final VoidCallback onToggleFullscreen;
  final VoidCallback? onMiniPlayer;

  /// The video before and after this one (UX-03). Both buttons show when
  /// either is set; the missing one stays inert.
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onSubtitles;
  final VoidCallback? onSettings;

  /// The panel is open on the Subtitles page (CC tinted).
  final bool subtitlesActive;

  /// The panel is open on its home page (gear tinted).
  final bool settingsActive;
  final List<Duration> chapters;

  /// Seek step of the −10 / +10 buttons (docs/08).
  static const seekStep = 10;

  /// Seconds one wheel notch over the seek bar moves (docs/08 — Mouse).
  static const wheelSeek = 5;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const gap = SizedBox(width: LumeSpacing.xs);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: LumeSizes.seekBarMargin / 2,
          ),
          // Wheel over the seek bar: ±5s per notch (docs/08 — Mouse).
          child: Listener(
            onPointerSignal: (event) {
              if (event is! PointerScrollEvent) return;
              final dy = event.scrollDelta.dy;
              if (dy == 0 || !state.isLoaded) return;
              GestureBinding.instance.pointerSignalResolver.register(
                event,
                (_) => onSeekRelative(dy < 0 ? wheelSeek : -wheelSeek),
              );
            },
            child: SeekBar(
              position: state.position,
              duration: state.duration,
              buffered: state.buffered,
              chapters: chapters,
              onSeek: onSeek,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            LumeSpacing.xxl,
            LumeSpacing.xs,
            LumeSpacing.xxl,
            LumeSpacing.lg,
          ),
          child: Row(
            children: [
              ControlButton(
                icon: state.playing ? LumeIcons.pause : LumeIcons.play,
                tooltip: state.playing ? l10n.playerPause : l10n.playerPlay,
                onPressed: onPlayPause,
              ),
              if (onPrevious != null || onNext != null) ...[
                gap,
                ControlButton(
                  key: const ValueKey('control-previous'),
                  icon: LumeIcons.skipBack,
                  tooltip: l10n.playerPreviousVideo,
                  onPressed: onPrevious,
                ),
                gap,
                ControlButton(
                  key: const ValueKey('control-next'),
                  icon: LumeIcons.skipForward,
                  tooltip: l10n.playerNextVideo,
                  onPressed: onNext,
                ),
              ],
              gap,
              ControlButton(
                icon: LumeIcons.back10,
                tooltip: l10n.playerBack10,
                onPressed: () => onSeekRelative(-seekStep),
              ),
              gap,
              ControlButton(
                icon: LumeIcons.forward10,
                tooltip: l10n.playerForward10,
                onPressed: () => onSeekRelative(seekStep),
              ),
              gap,
              VolumeButton(
                volume: state.volume,
                muted: state.muted,
                onToggleMute: onToggleMute,
                onVolumeChanged: onVolumeChanged,
              ),
              const SizedBox(width: LumeSpacing.md),
              Text(
                formatPlaybackProgress(state.position, state.duration),
                style: LumeType.mono.copyWith(color: context.lume.textPrimary),
              ),
              const Spacer(),
              if (onMiniPlayer != null) ...[
                ControlButton(
                  key: const ValueKey('control-mini-player'),
                  icon: LumeIcons.pictureInPicture2,
                  tooltip: l10n.playerMiniPlayer,
                  onPressed: onMiniPlayer,
                ),
                gap,
              ],
              if (onSubtitles != null) ...[
                ControlButton(
                  key: const ValueKey('control-subtitles'),
                  icon: LumeIcons.captions,
                  tooltip: l10n.playerSubtitles,
                  onPressed: onSubtitles,
                  active: subtitlesActive,
                ),
                gap,
              ],
              if (onSettings != null) ...[
                ControlButton(
                  key: const ValueKey('control-settings'),
                  icon: LumeIcons.settings,
                  tooltip: l10n.playerSettings,
                  onPressed: onSettings,
                  active: settingsActive,
                ),
                gap,
              ],
              ControlButton(
                icon: isFullscreen ? LumeIcons.minimize : LumeIcons.maximize,
                tooltip: isFullscreen
                    ? l10n.playerExitFullscreen
                    : l10n.playerFullscreen,
                onPressed: onToggleFullscreen,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
