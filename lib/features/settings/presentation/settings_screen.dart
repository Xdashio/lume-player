import 'package:lume/core/theme/tokens.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholder Settings screen: General · Playback · Subtitles · Music ·
/// Library · Accounts · About (docs/07). Real content arrives in P8-02.
class SettingsScreen extends StatelessWidget {
  /// Creates the Settings screen.
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          AppLocalizations.of(context).navSettings,
          style: LumeType.titleL.copyWith(color: LumeColors.textPrimary),
        ),
      ),
    );
  }
}
