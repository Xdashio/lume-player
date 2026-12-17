import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The common frame of a library page (P8-09): page padding, then the
/// content centered at no more than [LumeLayout.contentMaxWidth].
class PageFrame extends StatelessWidget {
  const PageFrame({
    required this.child,
    this.subPage = false,
    this.maxWidth = LumeLayout.contentMaxWidth,
    super.key,
  });

  final Widget child;

  /// Reached with a back arrow: less space on top (docs/06 — Layout).
  final bool subPage;

  final double maxWidth;

  @override
  Widget build(BuildContext context) => Padding(
    padding: subPage ? LumeLayout.subPagePadding : LumeLayout.pagePadding,
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    ),
  );
}

/// A page's title row: [leading] (a back arrow), the title in `titleL`, and
/// [actions] on the right, all [LumeLayout.headerHeight] high.
class PageHeader extends StatelessWidget {
  const PageHeader({
    required this.title,
    this.leading,
    this.actions = const [],
    super.key,
  });

  final String title;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: LumeLayout.headerHeight,
    child: Row(
      children: [
        if (leading != null) ...[
          leading!,
          const SizedBox(width: LumeSpacing.sm),
        ],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LumeType.titleL.copyWith(color: LumeColors.textPrimary),
            ),
          ),
        ),
        ...actions,
      ],
    ),
  );
}
