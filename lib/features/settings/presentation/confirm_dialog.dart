import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Asks [title] with [body] under it; true when [confirmLabel] is pressed,
/// null when the dialog was closed or cancelled.
Future<bool?> showSettingsConfirm(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
}) => showDialog<bool>(
  context: context,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      backgroundColor: context.lume.panel,
      title: Text(
        title,
        style: LumeType.title.copyWith(color: context.lume.textPrimary),
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(
          body,
          style: LumeType.body.copyWith(color: context.lume.textSecondary),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            l10n.actionCancel,
            style: LumeType.body.copyWith(color: context.lume.textSecondary),
          ),
        ),
        TextButton(
          key: const Key('confirm-ok'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            confirmLabel,
            style: LumeType.bodyStrong.copyWith(
              color: context.lume.textPrimary,
            ),
          ),
        ),
      ],
    );
  },
);
