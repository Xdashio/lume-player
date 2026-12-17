import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:material_ui/material_ui.dart';

/// A step button on the delay and offset pages (±ms, ±s): `tile` fill,
/// radius sm, label in `body` with even figures.
class PanelStepButton extends StatelessWidget {
  const PanelStepButton({
    super.key,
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
        color: context.lume.tile,
        borderRadius: BorderRadius.circular(LumeRadius.sm),
        child: FocusRing(
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(LumeRadius.sm),
            hoverColor: context.lume.tileHover,
            splashFactory: NoSplash.splashFactory,
            child: SizedBox(
              height: LumeSizes.minHit,
              child: Center(
                child: Text(
                  label,
                  style: LumeType.body.copyWith(
                    color: context.lume.textPrimary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
