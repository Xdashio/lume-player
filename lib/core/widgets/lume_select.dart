import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:material_ui/material_ui.dart';

/// Lume's pick-one-of-many control (docs/06 — Select, UX-10): a quiet
/// field that shows the current value and opens a [LumeMenu] with a check
/// beside it. It stands in for Material's drop-down, which looked like
/// another app.
class LumeSelect<T> extends StatefulWidget {
  const LumeSelect({
    required this.values,
    required this.label,
    required this.selected,
    required this.onChanged,
    this.placeholder,
    this.semanticLabel,
    this.width,
    super.key,
  });

  final List<T> values;
  final String Function(T value) label;

  /// The current value; when it isn't in [values] the field shows
  /// [placeholder] (the equalizer's "Custom").
  final T selected;
  final ValueChanged<T> onChanged;
  final String? placeholder;

  /// Read out before the value, e.g. "Preset".
  final String? semanticLabel;

  /// Fixed width; null fits the value.
  final double? width;

  @override
  State<LumeSelect<T>> createState() => _LumeSelectState<T>();
}

class _LumeSelectState<T> extends State<LumeSelect<T>> {
  final _menu = MenuController();
  bool _hover = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: _build);

  Widget _build(BuildContext context, BoxConstraints constraints) {
    final known = widget.values.contains(widget.selected);
    final text = known
        ? widget.label(widget.selected)
        : widget.placeholder ?? '';
    const radius = BorderRadius.all(Radius.circular(LumeRadius.sm));
    final width = widget.width;
    // The menu is at least as wide as the field.
    final menuWidth = width == null
        ? null
        : width.isFinite
        ? width
        : constraints.maxWidth.isFinite
        ? constraints.maxWidth
        : null;
    return LumeMenu(
      controller: _menu,
      minWidth: menuWidth,
      // A fixed-width field keeps its menu to the same width.
      maxWidth: width != null && width.isFinite ? menuWidth : null,
      entries: [
        for (final value in widget.values)
          LumeMenuItem(
            label: widget.label(value),
            selected: value == widget.selected,
            onSelected: () => widget.onChanged(value),
          ),
      ],
      builder: (context, controller, _) => Semantics(
        button: true,
        label: widget.semanticLabel,
        value: text,
        child: FocusRing(
          borderRadius: radius,
          child: MouseRegion(
            onEnter: (_) => setState(() => _hover = true),
            onExit: (_) => setState(() => _hover = false),
            child: InkWell(
              borderRadius: radius,
              splashFactory: NoSplash.splashFactory,
              onTap: () =>
                  controller.isOpen ? controller.close() : controller.open(),
              child: Container(
                width: widget.width,
                height: LumeSizes.minHit,
                padding: const EdgeInsets.only(
                  left: LumeSpacing.md,
                  right: LumeSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: _hover ? context.lume.tileHover : context.lume.tile,
                  borderRadius: radius,
                ),
                child: Row(
                  mainAxisSize: widget.width == null
                      ? MainAxisSize.min
                      : MainAxisSize.max,
                  children: [
                    Flexible(
                      fit: widget.width == null ? FlexFit.loose : FlexFit.tight,
                      child: FitTooltipText(
                        text,
                        style: LumeType.body.copyWith(
                          color: known
                              ? context.lume.textPrimary
                              : context.lume.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: LumeSpacing.sm),
                    Icon(
                      LumeIcons.chevronDown,
                      size: LumeSizes.selectChevron,
                      color: context.lume.textSecondary,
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
