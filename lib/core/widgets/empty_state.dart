import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// What an empty or failed view says in place of its content (docs/06,
/// D-17): a plain heading and one specific line, set on the content's
/// left edge, then its actions as text buttons. No stock icon and no pair
/// of pills. First run may put the Lume mark above it ([graphic]).
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.title,
    this.graphic,
    this.body,
    this.actions = const [],
    super.key,
  });

  /// Drawn above the heading, like the Lume mark on first run.
  final Widget? graphic;
  final String title;
  final String? body;

  /// Text buttons, in order of use. The first may be a [FilledButton] when
  /// it is the one thing to do on an empty library.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final body = this.body;
    final graphic = this.graphic;
    return Align(
      alignment: AlignmentDirectional.topStart,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: LumeSpacing.xl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: LumeSizes.emptyWidth),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (graphic != null) ...[
                graphic,
                const SizedBox(height: LumeSpacing.lg),
              ],
              Text(
                title,
                style: LumeType.title.copyWith(color: context.lume.textPrimary),
              ),
              if (body != null) ...[
                const SizedBox(height: LumeSpacing.xs),
                Text(
                  body,
                  style: LumeType.body.copyWith(
                    color: context.lume.textSecondary,
                  ),
                ),
              ],
              if (actions.isNotEmpty) ...[
                const SizedBox(height: LumeSpacing.md),
                // Text buttons sit with their label on the text's edge.
                Transform.translate(
                  offset: Offset(
                    actions.first is FilledButton ? 0 : -LumeSpacing.md,
                    0,
                  ),
                  child: Wrap(
                    spacing: LumeSpacing.xs,
                    runSpacing: LumeSpacing.xs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: actions,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
