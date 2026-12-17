import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A centred icon, heading, text and button: what an empty or failed
/// view shows in place of its content (docs/06, P8-06).
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    this.body,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final body = this.body;
    final action = this.action;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: LumeSizes.emptyIcon,
            color: context.lume.textTertiary,
          ),
          const SizedBox(height: LumeSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: LumeType.title.copyWith(color: context.lume.textPrimary),
          ),
          if (body != null) ...[
            const SizedBox(height: LumeSpacing.sm),
            Text(
              body,
              textAlign: TextAlign.center,
              style: LumeType.body.copyWith(color: context.lume.textSecondary),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: LumeSpacing.xl),
            action,
          ],
        ],
      ),
    );
  }
}
