import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// A button on a toast (docs/06 — Toast: optional action in `accent`).
typedef ToastAction = ({String label, VoidCallback onPressed});

/// Shows [message] as a toast: bottom center, `panel` background,
/// radius md, at most 420 wide, gone after [duration]: 3 seconds, or
/// [LumeMotion.toastWithAction] for an Undo (docs/06 — Toast).
///
/// [actions] become `accent` buttons; pressing one closes the toast. One
/// action sits beside the message, two or more go on a row under it.
/// A newer toast replaces the one showing. The returned future says how the
/// toast closed (null when there is nowhere to show it).
Future<SnackBarClosedReason?> showToast(
  BuildContext context,
  String message, {
  List<ToastAction> actions = const [],
  Duration duration = LumeMotion.toast,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return Future.value();
  messenger.hideCurrentSnackBar();
  final text = Text(
    message,
    style: LumeType.body.copyWith(color: context.lume.textPrimary),
  );
  final buttons = [
    for (final action in actions)
      TextButton(
        onPressed: () {
          messenger.hideCurrentSnackBar(reason: SnackBarClosedReason.action);
          action.onPressed();
        },
        child: Text(
          action.label,
          style: LumeType.bodyStrong.copyWith(color: context.lume.textPrimary),
        ),
      ),
  ];
  final controller = messenger.showSnackBar(
    SnackBar(
      // One action sits beside the text; more go on a row under it so the
      // text keeps the toast's width.
      content: switch (buttons.length) {
        0 => text,
        1 => Row(
          children: [
            Expanded(child: text),
            ...buttons,
          ],
        ),
        _ => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            text,
            const SizedBox(height: LumeSpacing.xs),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: LumeSpacing.xs,
              children: buttons,
            ),
          ],
        ),
      },
      behavior: SnackBarBehavior.floating,
      width: LumeSizes.toastMaxWidth,
      backgroundColor: context.lume.panel,
      duration: duration,
      // A hairline keeps the toast apart from a dark page (UX-05).
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LumeRadius.md),
        side: BorderSide(color: context.lume.divider),
      ),
    ),
  );
  return controller.closed;
}
