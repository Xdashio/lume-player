import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The common frame of a library page (D-03): the page starts at the
/// sidebar's edge with [LumeLayout.gutter] on both sides and grows with the
/// window. Nothing is centered and nothing is capped.
class PageFrame extends StatelessWidget {
  const PageFrame({required this.child, this.subPage = false, super.key});

  final Widget child;

  /// Reached with a back arrow: less space on top (docs/06 — Layout).
  final bool subPage;

  @override
  Widget build(BuildContext context) => Padding(
    padding: subPage ? LumeLayout.subPagePadding : LumeLayout.pagePadding,
    child: child,
  );
}

/// Keeps reading text at [LumeLayout.readingMaxWidth] at most, against the
/// left edge.
class ReadingWidth extends StatelessWidget {
  const ReadingWidth({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topLeft,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: LumeLayout.readingMaxWidth),
      child: child,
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
        if (leading case final leading?) ...[
          leading,
          const SizedBox(width: LumeSpacing.sm),
        ],
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LumeType.titleL.copyWith(color: context.lume.textPrimary),
            ),
          ),
        ),
        ...actions,
      ],
    ),
  );
}
