import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:material_ui/material_ui.dart';

/// On/off switch (docs/06 — Toggle): 36×20 pill. On = `accent` with a white
/// knob; off = `tile` with a `textSecondary` knob.
class PanelToggle extends StatelessWidget {
  const PanelToggle({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final duration = LumeMotion.durationOf(context, LumeMotion.fast);
    const knob = LumeSizes.toggleHeight - 2 * LumeSizes.toggleInset;
    final onChanged = this.onChanged;
    return Semantics(
      toggled: value,
      label: semanticLabel,
      excludeSemantics: true,
      child: FocusRing(
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        child: InkWell(
          onTap: onChanged == null ? null : () => onChanged(!value),
          customBorder: const StadiumBorder(),
          splashFactory: NoSplash.splashFactory,
          child: AnimatedContainer(
            duration: duration,
            curve: LumeMotion.fastCurve,
            width: LumeSizes.toggleWidth,
            height: LumeSizes.toggleHeight,
            padding: const EdgeInsets.all(LumeSizes.toggleInset),
            decoration: BoxDecoration(
              color: value ? context.lume.accent : context.lume.tile,
              borderRadius: BorderRadius.circular(LumeRadius.pill),
            ),
            child: AnimatedAlign(
              duration: duration,
              curve: LumeMotion.fastCurve,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: duration,
                width: knob,
                height: knob,
                decoration: BoxDecoration(
                  color: value ? context.lume.knob : context.lume.textSecondary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
