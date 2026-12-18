import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Asks for a playlist's name, making one or renaming one (docs/07 ·
/// Playlists). Returns the name as typed, or null when the dialog was
/// closed.
Future<String?> showPlaylistNameDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String initial = '',
}) => showDialog<String>(
  context: context,
  builder: (context) =>
      _NameDialog(title: title, confirmLabel: confirmLabel, initial: initial),
);

/// Asks whether playlist [name] should really go (docs/07 · Playlists).
/// Returns true when confirmed, null when the dialog was closed.
Future<bool?> showDeletePlaylistDialog(BuildContext context, String name) =>
    showDialog<bool>(
      context: context,
      builder: (context) => _DeleteDialog(name: name),
    );

class _NameDialog extends StatefulWidget {
  const _NameDialog({
    required this.title,
    required this.confirmLabel,
    required this.initial,
  });

  final String title;
  final String confirmLabel;
  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _name = TextEditingController(
    text: widget.initial,
  );
  late String _typed = widget.initial;

  @override
  void initState() {
    super.initState();
    // Renaming starts with the whole name selected, so typing replaces it.
    _name.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _name.text.length,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _confirm() {
    final clean = _name.text.trim();
    if (clean.isEmpty) return;
    Navigator.of(context).pop(clean);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      // Solid: these open over Now Playing's song lists too (UX-07), where
      // the see-through panel let the rows show through the text.
      backgroundColor: context.lume.panel.withValues(alpha: 1),
      title: Text(
        widget.title,
        style: LumeType.title.copyWith(color: context.lume.textPrimary),
      ),
      content: SizedBox(
        width: LumeSizes.musicSearchWidth,
        child: TextField(
          controller: _name,
          autofocus: true,
          onChanged: (value) => setState(() => _typed = value),
          onSubmitted: (_) => _confirm(),
          style: LumeType.body.copyWith(color: context.lume.textPrimary),
          cursorColor: context.lume.accent,
          decoration: InputDecoration(
            isDense: true,
            hintText: l10n.musicPlaylistNameHint,
            hintStyle: LumeType.body.copyWith(color: context.lume.textTertiary),
            filled: true,
            fillColor: context.lume.tile,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: LumeSpacing.sm,
              vertical: LumeSpacing.sm,
            ),
            // A hairline, firmer while typing, so the field reads as a
            // field on the panel (UX-09).
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(LumeRadius.sm),
              borderSide: BorderSide(color: context.lume.panelBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(LumeRadius.sm),
              borderSide: BorderSide(color: context.lume.textSecondary),
            ),
          ),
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
        FilledButton(
          // Nothing to save until a name is typed.
          onPressed: _typed.trim().isEmpty ? null : _confirm,
          child: Text(widget.confirmLabel),
        ),
      ],
    );
  }
}

class _DeleteDialog extends StatelessWidget {
  const _DeleteDialog({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      // Solid: these open over Now Playing's song lists too (UX-07), where
      // the see-through panel let the rows show through the text.
      backgroundColor: context.lume.panel.withValues(alpha: 1),
      title: Text(
        l10n.musicDeletePlaylistTitle(name),
        style: LumeType.title.copyWith(color: context.lume.textPrimary),
      ),
      content: Text(
        l10n.musicDeletePlaylistBody,
        style: LumeType.body.copyWith(color: context.lume.textSecondary),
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
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            l10n.musicPlaylistDelete,
            style: LumeType.bodyStrong.copyWith(
              color: context.lume.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
