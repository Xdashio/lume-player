import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/settings/presentation/about_section.dart';
import 'package:lume/features/settings/presentation/accounts_section.dart';
import 'package:lume/features/settings/presentation/appearance_section.dart';
import 'package:lume/features/settings/presentation/audio_section.dart';
import 'package:lume/features/settings/presentation/general_section.dart';
import 'package:lume/features/settings/presentation/library_section.dart';
import 'package:lume/features/settings/presentation/music_section.dart';
import 'package:lume/features/settings/presentation/playback_section.dart';
import 'package:lume/features/settings/presentation/subtitles_section.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Settings (docs/07): General · Playback · Subtitles · Audio · Music ·
/// Library · Accounts · About, then Reset to defaults (P8-02).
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
                const GeneralSettingsSection(),
                const PlaybackSettingsSection(),
                const SubtitleSettingsSection(),
                const AudioSettingsSection(),
                const MusicSettingsSection(),
                const LibrarySettingsSection(),
                SettingsSectionTitle(l10n.settingsAccounts),
                const SizedBox(height: LumeSpacing.sm),
                const OpenSubtitlesAccountCard(),
                const SizedBox(height: LumeSpacing.xxl),
                const AboutSettingsSection(),
                const ResetSettingsButton(),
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
