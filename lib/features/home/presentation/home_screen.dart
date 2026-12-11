import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Placeholder Home screen: recent videos, "Open file", drop zone.
/// Real content arrives in P1-06 (docs/11-ROADMAP.md).
class HomeScreen extends StatelessWidget {
  /// Creates the Home screen.
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppLocalizations.of(context).navHome,
              style: LumeType.titleL.copyWith(color: LumeColors.textPrimary),
            ),
            if (kDebugMode) ...[
              const SizedBox(height: LumeSpacing.md),
              OutlinedButton(
                onPressed: () => context.go('/spike'),
                child: const Text('Open /spike (P0-04)'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
