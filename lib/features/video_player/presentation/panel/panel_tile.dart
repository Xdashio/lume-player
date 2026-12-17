import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:material_ui/material_ui.dart';

/// Panel home tile (docs/06 — Tile): 105×62, `tile` background, radius md,
/// padding 12. The value first in `bodyStrong`, its label under it in
/// `caption` (D-17: no icon, the value is what you came to read). Hover
/// lightens to `tileHover`; click opens its sub-page.
class PanelTile extends StatelessWidget {
  const PanelTile({
    required this.label,
    required this.value,
    this.onTap,
    super.key,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(LumeRadius.md);
    return Semantics(
      button: true,
      label: '$label, $value',
      excludeSemantics: true,
      child: SizedBox(
        width: LumeSizes.tileWidth,
        height: LumeSizes.tileHeight,
        child: Material(
          color: context.lume.tile,
          borderRadius: radius,
          child: FocusRing(
            borderRadius: radius,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              hoverColor: context.lume.tileHover,
              focusColor: context.lume.tileHover,
              splashFactory: NoSplash.splashFactory,
              child: Padding(
                padding: const EdgeInsets.all(LumeSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // A value a little too wide shrinks to fit rather than
                    // losing its end ("English 5.1", not "English …").
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        value,
                        maxLines: 1,
                        softWrap: false,
                        style: LumeType.bodyStrong.copyWith(
                          color: context.lume.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LumeType.caption.copyWith(
                        color: context.lume.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
