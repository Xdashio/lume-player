import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_slider.dart';
import 'package:lume/features/video_player/presentation/widgets/control_button.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Mute button whose volume slider expands on hover (docs/06 — Control bar).
///
/// [volume] is 0–100; boost above 100 lives in the panel (phase 2), so the
/// slider tops out at 100.
class VolumeButton extends StatefulWidget {
  const VolumeButton({
    required this.volume,
    required this.muted,
    required this.onToggleMute,
    required this.onVolumeChanged,
    this.alwaysOpen = false,
    super.key,
  });

  final double volume;
  final bool muted;
  final VoidCallback onToggleMute;
  final ValueChanged<double> onVolumeChanged;

  /// Keeps the slider out, for a bar with room for it (the music bar from
  /// [LumeSizes.miniBarWide]); otherwise it opens on hover or focus.
  final bool alwaysOpen;

  @override
  State<VolumeButton> createState() => _VolumeButtonState();
}

class _VolumeButtonState extends State<VolumeButton> {
  bool _expanded = false;

  IconData get _icon {
    if (widget.muted || widget.volume <= 0) return LumeIcons.volumeX;
    if (widget.volume < 50) return LumeIcons.volume1;
    return LumeIcons.volume2;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final level = (widget.volume / 100).clamp(0.0, 1.0);
    final duration = LumeMotion.durationOf(context, LumeMotion.base);

    return MouseRegion(
      onEnter: (_) => setState(() => _expanded = true),
      onExit: (_) => setState(() => _expanded = false),
      child: Focus(
        skipTraversal: true,
        canRequestFocus: false,
        // Not a node of its own: it would merge the mute button and the
        // volume slider into one control for a screen reader (P8-04).
        includeSemantics: false,
        onFocusChange: (focused) => setState(() => _expanded = focused),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ControlButton(
              icon: _icon,
              tooltip: widget.muted ? l10n.playerUnmute : l10n.playerMute,
              onPressed: widget.onToggleMute,
            ),
            AnimatedContainer(
              duration: duration,
              curve: LumeMotion.baseCurve,
              width: _expanded || widget.alwaysOpen
                  ? LumeSizes.volumeSlider
                  : 0,
              height: LumeSizes.minHit,
              child: ClipRect(
                child: OverflowBox(
                  alignment: Alignment.centerLeft,
                  minWidth: LumeSizes.volumeSlider,
                  maxWidth: LumeSizes.volumeSlider,
                  child: LumeSlider(
                    value: widget.muted ? 0 : level,
                    semanticLabel: l10n.playerVolume,
                    onChanged: (v) => widget.onVolumeChanged(v * 100),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
