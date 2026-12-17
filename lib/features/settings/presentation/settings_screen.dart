import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/features/settings/presentation/accounts_section.dart';
import 'package:lume/features/settings/presentation/music_section.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Settings (docs/07): for now Music and Accounts. General · Playback ·
/// Subtitles · Library · About arrive in P8-02. Wide windows show two
/// columns; narrower ones one centered column (P8-09).
class SettingsScreen extends StatelessWidget {
  /// Creates the Settings screen.
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    const music = MusicSettingsSection();
    final accounts = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsSectionTitle(l10n.settingsAccounts),
        const SizedBox(height: LumeSpacing.sm),
        const OpenSubtitlesAccountCard(),
      ],
    );
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: LumeSpacing.xxxl),
        child: PageFrame(
          maxWidth: LumeLayout.settingsTwoColumns,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final twoColumns =
                  constraints.maxWidth >= LumeLayout.settingsTwoColumns;
              final header = [
                PageHeader(title: l10n.navSettings),
                const SizedBox(height: LumeLayout.headerGap),
              ];
              if (twoColumns) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ...header,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Expanded(child: music),
                        const SizedBox(width: LumeLayout.settingsColumnGap),
                        Expanded(child: accounts),
                      ],
                    ),
                  ],
                );
              }
              // One column: the title sits in the same centered column as
              // the cards so their left edges line up.
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: LumeLayout.settingsColumn,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [...header, music, accounts],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The card every Settings section sits in (P8-09): `panel` background,
/// 1px border, radius md, padding xl.
class SettingsCard extends StatelessWidget {
  const SettingsCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: LumeColors.panel,
      borderRadius: BorderRadius.circular(LumeRadius.md),
      border: Border.all(color: LumeColors.panelBorder),
    ),
    child: Padding(padding: const EdgeInsets.all(LumeSpacing.xl), child: child),
  );
}

/// A section caption in Settings, drawn in capitals.
class SettingsSectionTitle extends StatelessWidget {
  const SettingsSectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text.toUpperCase(),
      style: LumeType.caption.copyWith(color: LumeColors.textSecondary),
    ),
  );
}
