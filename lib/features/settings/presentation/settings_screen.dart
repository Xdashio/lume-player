import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/settings/presentation/accounts_section.dart';
import 'package:lume/features/settings/presentation/appearance_section.dart';
import 'package:lume/features/settings/presentation/music_section.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Settings (docs/07): for now Appearance, Music and Accounts. General · Playback ·
/// Subtitles · Library · About arrive in P8-02.
class SettingsScreen extends StatelessWidget {
  /// Creates the Settings screen.
  const SettingsScreen({super.key});

  /// Widest the settings column grows.
  static const maxWidth = 560.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(LumeSpacing.xxxl),
        child: Align(
          alignment: Alignment.topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.navSettings,
                  style: LumeType.titleL.copyWith(
                    color: context.lume.textPrimary,
                  ),
                ),
                const SizedBox(height: LumeSpacing.xxl),
                const AppearanceSettingsSection(),
                const MusicSettingsSection(),
                SettingsSectionTitle(l10n.settingsAccounts),
                const SizedBox(height: LumeSpacing.sm),
                const OpenSubtitlesAccountCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }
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
      style: LumeType.caption.copyWith(color: context.lume.textSecondary),
    ),
  );
}
