import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/languages.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/track_labels.dart'
    show languageName;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A preferred-languages list (`subs.preferredLangs`,
/// `audio.preferredLangs`): chips in order, each with a remove button,
/// and an Add language menu of the ones not yet listed.
class LanguageList extends StatelessWidget {
  const LanguageList({required this.codes, required this.onChanged, super.key});

  /// Two-letter codes, first choice first.
  final List<String> codes;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final left = [
      for (final code in pickableLanguages.keys)
        if (!codes.contains(code)) code,
    ]..sort((a, b) => _name(a).compareTo(_name(b)));
    return Wrap(
      spacing: LumeSpacing.sm,
      runSpacing: LumeSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final (i, code) in codes.indexed)
          InputChip(
            key: Key('lang-$code'),
            label: Text(
              '${i + 1}. ${_name(code)}',
              style: LumeType.body.copyWith(color: context.lume.textPrimary),
            ),
            backgroundColor: context.lume.tileHover,
            side: BorderSide(color: context.lume.divider),
            deleteIcon: const Icon(LucideIcons.x, size: 14),
            deleteButtonTooltipMessage: l10n.settingsRemoveLanguage(
              _name(code),
            ),
            onDeleted: () => onChanged([...codes]..remove(code)),
          ),
        if (left.isNotEmpty)
          PopupMenuButton<String>(
            key: const Key('lang-add'),
            tooltip: l10n.settingsAddLanguage,
            color: context.lume.panel,
            onSelected: (code) => onChanged([...codes, code]),
            itemBuilder: (context) => [
              for (final code in left)
                PopupMenuItem(
                  value: code,
                  child: Text(
                    _name(code),
                    style: LumeType.body.copyWith(
                      color: context.lume.textPrimary,
                    ),
                  ),
                ),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: LumeSpacing.sm,
                vertical: LumeSpacing.xs,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    LucideIcons.plus,
                    size: 16,
                    color: context.lume.textPrimary,
                  ),
                  const SizedBox(width: LumeSpacing.xs),
                  Text(
                    l10n.settingsAddLanguage,
                    style: LumeType.bodyStrong.copyWith(
                      color: context.lume.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  static String _name(String code) => languageName(code) ?? code;
}
