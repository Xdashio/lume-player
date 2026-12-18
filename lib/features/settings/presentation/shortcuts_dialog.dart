import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// One row of the shortcuts list: the keys and what they do.
typedef ShortcutLine = ({String keys, String action});

/// The keyboard shortcuts people use most (docs/08), in three groups.
/// [mod] is Ctrl, or ⌘ on macOS. Key names aren't translated.
List<(String, List<ShortcutLine>)> shortcutGroups(
  AppLocalizations l10n,
  String mod,
) => [
  (
    l10n.shortcutsGlobal,
    [
      (keys: '$mod+O', action: l10n.shortcutOpen),
      (keys: '$mod+K', action: l10n.shortcutSearch),
      (keys: '$mod+1 … 4', action: l10n.shortcutPages),
      (keys: '$mod+,', action: l10n.shortcutSettings),
      (keys: '$mod+Shift+Q', action: l10n.shortcutQueue),
      (keys: '$mod+B', action: l10n.shortcutSidebar),
      (keys: 'Alt+← / →', action: l10n.shortcutBackForward),
      (keys: '$mod+Q', action: l10n.shortcutQuit),
    ],
  ),
  (
    l10n.shortcutsVideo,
    [
      (keys: 'Space / K', action: l10n.shortcutPlayPause),
      (keys: '← / →', action: l10n.shortcutSeek),
      (keys: 'Shift+← / →', action: l10n.shortcutSeekLong),
      (keys: '0 … 9', action: l10n.shortcutJump),
      (keys: ', / .', action: l10n.shortcutFrame),
      (keys: '↑ / ↓', action: l10n.shortcutVolume),
      (keys: 'M', action: l10n.shortcutMute),
      (keys: 'F', action: l10n.shortcutFullscreen),
      (keys: 'C', action: l10n.shortcutSubtitles),
      (keys: 'V', action: l10n.shortcutSubtitleTrack),
      (keys: 'B', action: l10n.shortcutAudioTrack),
      (keys: 'Z / X', action: l10n.shortcutSubtitleOffset),
      (keys: '[ / ] / Backspace', action: l10n.shortcutSpeed),
      (keys: 'S', action: l10n.shortcutScreenshot),
      (keys: 'P', action: l10n.shortcutMiniPlayer),
      (keys: 'N / Shift+N', action: l10n.shortcutNextFile),
      (keys: 'G', action: l10n.shortcutPanel),
    ],
  ),
  (
    l10n.shortcutsMusic,
    [
      (keys: 'Space', action: l10n.shortcutPlayPause),
      (keys: '$mod+← / →', action: l10n.shortcutTrack),
      (keys: '$mod+↑ / ↓', action: l10n.shortcutVolume),
      (keys: '$mod+S', action: l10n.shortcutShuffle),
      (keys: '$mod+R', action: l10n.shortcutRepeat),
      (keys: '$mod+L', action: l10n.shortcutLyrics),
      (keys: '$mod+E', action: l10n.shortcutEqualizer),
      (keys: '$mod+A', action: l10n.shortcutPickAll),
    ],
  ),
];

/// Settings → About → Keyboard shortcuts (UX-11): the list from docs/08,
/// grouped, keys in a fixed column on the left.
Future<void> showShortcutsDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.lume;
    final mod = Theme.of(context).platform == TargetPlatform.macOS
        ? '⌘'
        : 'Ctrl';
    return AlertDialog(
      key: const Key('shortcuts-dialog'),
      backgroundColor: palette.panel,
      title: Text(
        l10n.shortcutsTitle,
        style: LumeType.title.copyWith(color: palette.textPrimary),
      ),
      content: SizedBox(
        width: LumeSizes.shortcutsDialogWidth,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (title, lines) in shortcutGroups(l10n, mod)) ...[
                Padding(
                  padding: const EdgeInsets.only(
                    top: LumeSpacing.md,
                    bottom: LumeSpacing.sm,
                  ),
                  child: Text(
                    title,
                    style: LumeType.bodyStrong.copyWith(
                      color: palette.textPrimary,
                    ),
                  ),
                ),
                for (final line in lines) _ShortcutRow(line: line),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const Key('shortcuts-close'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            l10n.actionClose,
            style: LumeType.bodyStrong.copyWith(color: palette.textPrimary),
          ),
        ),
      ],
    );
  },
);

class _ShortcutRow extends StatelessWidget {
  const _ShortcutRow({required this.line});

  final ShortcutLine line;

  @override
  Widget build(BuildContext context) {
    final palette = context.lume;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: LumeSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: LumeSizes.shortcutsKeyColumn,
            child: Text(
              line.keys,
              style: LumeType.body.copyWith(
                color: palette.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: LumeSpacing.md),
          Expanded(
            child: Text(
              line.action,
              style: LumeType.body.copyWith(color: palette.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
