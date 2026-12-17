import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Round icon button used in the control bar and top bar (docs/06).
///
/// Icon 22 in `textPrimary`, 36×36 hit area, `controlHover` circle on hover,
/// 2px `accent` focus ring. Activates with click, Enter or Space when focused.
/// A null [onPressed] keeps the button visible but inert. [active] tints
/// the icon `accent` while what the button opens is showing.
class ControlButton extends StatefulWidget {
  const ControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.active = false,
    super.key,
  });

  final IconData icon;

  /// Tooltip and semantics label, with the shortcut in brackets.
  final String tooltip;
  final VoidCallback? onPressed;

  /// Whether the thing this button opens is showing now.
  final bool active;

  @override
  State<ControlButton> createState() => _ControlButtonState();
}

class _ControlButtonState extends State<ControlButton> {
  bool _hovered = false;
  bool _focused = false;

  void _activate() => widget.onPressed?.call();

  @override
  Widget build(BuildContext context) {
    final duration = LumeMotion.durationOf(context, LumeMotion.fast);
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        // Always its own node, so a neighbour never merges into it.
        container: true,
        button: true,
        enabled: widget.onPressed != null,
        toggled: widget.active ? true : null,
        label: widget.tooltip,
        excludeSemantics: true,
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          onShowHoverHighlight: (value) => setState(() => _hovered = value),
          onShowFocusHighlight: (value) => setState(() => _focused = value),
          actions: <Type, Action<Intent>>{
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                _activate();
                return null;
              },
            ),
          },
          child: GestureDetector(
            onTap: _activate,
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: duration,
              curve: LumeMotion.fastCurve,
              width: LumeSizes.minHit,
              height: LumeSizes.minHit,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _hovered ? context.lume.controlHover : null,
                border: _focused
                    ? Border.all(
                        color: context.lume.accent,
                        width: LumeSizes.focusRing,
                      )
                    : null,
              ),
              child: Icon(
                widget.icon,
                color: widget.active
                    ? context.lume.accent
                    : context.lume.textPrimary,
                size: LumeSizes.controlIcon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
