import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/empty_state.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// The file name of [media] (a path or file:// URI), or null.
String? failedFileName(String? media) {
  if (media == null || media.isEmpty) return null;
  final path = media.startsWith('file://')
      ? Uri.parse(media).toFilePath()
      : media;
  return p.basename(path);
}

/// Shown over the black video area when the file can't be played
/// (P8-06): damaged, cut short or in a format mpv can't read. Names the
/// file and offers another one or Home.
class OpenFailedView extends StatelessWidget {
  const OpenFailedView({
    required this.fileName,
    required this.onOpenAnother,
    required this.onBack,
    super.key,
  });

  /// The file that failed, without its folder.
  final String? fileName;

  /// Shows the file dialog.
  final VoidCallback onOpenAnother;

  /// Leaves the player for Home.
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final name = fileName;
    return ColoredBox(
      color: context.lume.surface,
      child: EmptyState(
        icon: LucideIcons.fileX,
        title: l10n.playerCantPlay,
        body: [
          if (name != null && name.isNotEmpty) name,
          l10n.playerCantPlayBody,
        ].join('\n'),
        action: Wrap(
          spacing: LumeSpacing.md,
          runSpacing: LumeSpacing.sm,
          alignment: WrapAlignment.center,
          children: [
            FilledButton.icon(
              autofocus: true,
              onPressed: onOpenAnother,
              icon: const Icon(LucideIcons.folderOpen, size: 18),
              label: Text(l10n.playerOpenAnother),
            ),
            OutlinedButton(onPressed: onBack, child: Text(l10n.playerBackHome)),
          ],
        ),
      ),
    );
  }
}
