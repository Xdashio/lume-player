import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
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
    // The player is dark in both modes (D-02), so this view is too.
    return Theme(
      data: lumeTheme(),
      child: Builder(
        builder: (context) => ColoredBox(
          color: LumeColors.bg,
          child: Padding(
            padding: const EdgeInsets.all(LumeLayout.gutter),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: LumeSizes.emptyWidth,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.playerCantPlay,
                      style: LumeType.display.copyWith(
                        color: context.lume.textPrimary,
                      ),
                    ),
                    if (name != null && name.isNotEmpty) ...[
                      const SizedBox(height: LumeSpacing.sm),
                      Text(
                        name,
                        style: LumeType.bodyStrong.copyWith(
                          color: context.lume.textPrimary,
                        ),
                      ),
                    ],
                    const SizedBox(height: LumeSpacing.xs),
                    Text(
                      l10n.playerCantPlayBody,
                      style: LumeType.body.copyWith(
                        color: context.lume.textSecondary,
                      ),
                    ),
                    const SizedBox(height: LumeSpacing.lg),
                    // Real buttons, not text links (UX-03).
                    Wrap(
                      spacing: LumeSpacing.md,
                      runSpacing: LumeSpacing.sm,
                      children: [
                        FilledButton.icon(
                          key: const ValueKey('open-failed-another'),
                          autofocus: true,
                          onPressed: onOpenAnother,
                          icon: const Icon(LumeIcons.folderOpen, size: 18),
                          label: Text(l10n.playerOpenAnother),
                        ),
                        OutlinedButton(
                          key: const ValueKey('open-failed-back'),
                          onPressed: onBack,
                          child: Text(l10n.playerBackHome),
                        ),
                      ],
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
