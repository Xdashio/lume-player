import 'package:lume/core/theme/tokens.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholder video player screen. Renders without the left rail
/// (docs/07 — navigation map). Real content arrives in P1-03.
class PlayerScreen extends StatelessWidget {
  /// Creates the video player screen.
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LumeColors.bg,
      body: Center(
        child: Text(
          AppLocalizations.of(context).screenVideoPlayer,
          style: LumeType.titleL.copyWith(color: LumeColors.textPrimary),
        ),
      ),
    );
  }
}
