import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The panel's first page. A shell for now: P2-02 adds the tiles, sleep
/// timer and subtitles toggle (docs/07 — Panel pages → Home).
PanelPage panelHomePage() => PanelPage(builder: (_) => const _PanelHome());

class _PanelHome extends StatelessWidget {
  const _PanelHome();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final navigator = PanelNavigator.of(context);

    void open(String title) => navigator.push(
      PanelPage(title: title, builder: (_) => const _ComingSoon()),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PanelRow(
          icon: LucideIcons.timer,
          label: l10n.panelPlaybackSettings,
          chevron: true,
          onTap: () => open(l10n.panelPlaybackSettings),
        ),
        PanelRow(
          icon: LucideIcons.captions,
          label: l10n.panelSubtitleSettings,
          chevron: true,
          onTap: () => open(l10n.panelSubtitleSettings),
        ),
      ],
    );
  }
}

class _ComingSoon extends StatelessWidget {
  const _ComingSoon();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: LumeSpacing.sm),
      child: Text(
        AppLocalizations.of(context).panelComingSoon,
        style: LumeType.body.copyWith(color: LumeColors.textSecondary),
      ),
    );
  }
}
