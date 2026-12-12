import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A button on a toast (docs/06 — Toast: optional action in `accent`).
typedef ToastAction = ({String label, VoidCallback onPressed});

/// Shows [message] as a toast: bottom center, `panel` background,
/// radius md, at most 420 wide, gone after 3 seconds (docs/06 — Toast).
///
/// [actions] become `accent` buttons; pressing one closes the toast.
/// A newer toast replaces the one showing. The returned future says how the
/// toast closed (null when there is nowhere to show it).
Future<SnackBarClosedReason?> showToast(
  BuildContext context,
  String message, {
  List<ToastAction> actions = const [],
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return Future.value();
  messenger.hideCurrentSnackBar();
  final text = Text(
    message,
    style: LumeType.body.copyWith(color: LumeColors.textPrimary),
  );
  final controller = messenger.showSnackBar(
    SnackBar(
      content: actions.isEmpty
          ? text
          : Row(
              children: [
                Expanded(child: text),
                for (final action in actions)
                  TextButton(
                    onPressed: () {
                      messenger.hideCurrentSnackBar(
                        reason: SnackBarClosedReason.action,
                      );
                      action.onPressed();
                    },
                    child: Text(
                      action.label,
                      style: LumeType.bodyStrong.copyWith(
                        color: LumeColors.accent,
                      ),
                    ),
                  ),
              ],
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
  return controller.closed;
}
