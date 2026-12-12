import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Shows [message] as a toast: bottom center, `panel` background,
/// radius md, at most 420 wide, gone after 3 seconds (docs/06 — Toast).
///
/// A newer toast replaces the one showing.
void showToast(BuildContext context, String message) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: LumeType.body.copyWith(color: LumeColors.textPrimary),
        ),
        behavior: SnackBarBehavior.floating,
        width: LumeSizes.toastMaxWidth,
        backgroundColor: LumeColors.panel,
        duration: LumeMotion.toast,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(LumeRadius.md),
        ),
      ),
    );
}
