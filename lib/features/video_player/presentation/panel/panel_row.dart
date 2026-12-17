import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:material_ui/material_ui.dart';

/// Panel row (docs/06 — Row): 44 high, optional 16px leading icon in
/// `textSecondary`, label in `body`, then an optional value and a trailing
/// chevron, check (when [selected]) or control.
class PanelRow extends StatelessWidget {
  const PanelRow({
    required this.label,
    this.icon,
    this.value,
    this.trailing,
    this.selected = false,
    this.chevron = false,
    this.onTap,
    super.key,
  });

  final String label;
  final IconData? icon;

  /// Shown before the trailing part in `textSecondary` (e.g. "Off").
  final String? value;

  /// A control at the end, such as a `PanelToggle`.
  final Widget? trailing;

  /// Shows a check in `accent` at the end.
  final bool selected;

  /// Shows a chevron at the end: the row opens a sub-page.
  final bool chevron;

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final value = this.value;
    final trailing = this.trailing;
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: FocusRing(
        borderRadius: BorderRadius.circular(LumeRadius.sm),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          hoverColor: context.lume.controlHover,
          focusColor: context.lume.controlHover,
          splashFactory: NoSplash.splashFactory,
          child: SizedBox(
            height: LumeSizes.panelRow,
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: LumeSizes.panelRowIcon,
                    color: context.lume.textSecondary,
                  ),
                  const SizedBox(width: LumeSpacing.md),
                ],
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LumeType.body.copyWith(
                      color: context.lume.textPrimary,
                    ),
                  ),
                ),
                if (value != null) ...[
                  const SizedBox(width: LumeSpacing.sm),
                  Text(
                    value,
                    style: LumeType.body.copyWith(
                      color: context.lume.textSecondary,
                    ),
                  ),
                ],
                if (selected) ...[
                  const SizedBox(width: LumeSpacing.sm),
                  Icon(
                    LucideIcons.check,
                    size: LumeSizes.panelRowIcon,
                    color: context.lume.accent,
                  ),
                ] else if (trailing != null) ...[
                  const SizedBox(width: LumeSpacing.sm),
                  trailing,
                ] else if (chevron) ...[
                  const SizedBox(width: LumeSpacing.xs),
                  Icon(
                    LucideIcons.chevronRight,
                    size: LumeSizes.panelRowIcon,
                    color: context.lume.textSecondary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
