import 'package:lume/core/theme/tokens.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholder Music screen: Songs/Albums/Artists/Playlists tabs.
/// Real content arrives in P5-03 (docs/11-ROADMAP.md).
class MusicScreen extends StatelessWidget {
  /// Creates the Music screen.
  const MusicScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Text(
          AppLocalizations.of(context).navMusic,
          style: LumeType.titleL.copyWith(color: LumeColors.textPrimary),
        ),
      ),
    );
  }
}
