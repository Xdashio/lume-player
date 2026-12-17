import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → General (docs/07): how to open files with Lume. Theme joins
/// it in P8-07.
class GeneralSettingsSection extends StatelessWidget {
  const GeneralSettingsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SettingsSection(
      title: l10n.settingsGeneral,
      children: [
        SettingsLabel(
          title: l10n.settingsOpenWith,
          hint: l10n.settingsOpenWithHint,
        ),
      ],
    );
  }
}
