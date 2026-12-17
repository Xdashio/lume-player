import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Sub-page header (docs/06 — Floating panel): back arrow, title in `body`
/// 600, optional right action.
class PanelHeader extends StatelessWidget {
  const PanelHeader({required this.title, this.onBack, this.action, super.key});

  final String title;
  final VoidCallback? onBack;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: LumeSizes.panelRow,
      child: Row(
        children: [
          if (onBack != null)
            IconButton(
              onPressed: onBack,
              tooltip: l10n.panelBack,
              icon: const Icon(LucideIcons.chevronLeft),
              iconSize: LumeSizes.panelRowIcon + 2,
              color: context.lume.textPrimary,
              hoverColor: context.lume.controlHover,
              constraints: const BoxConstraints.tightFor(
                width: LumeSizes.minHit,
                height: LumeSizes.minHit,
              ),
              padding: EdgeInsets.zero,
            )
          else
            const SizedBox(width: LumeSpacing.sm),
          const SizedBox(width: LumeSpacing.xs),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LumeType.body.copyWith(
                  color: context.lume.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}
