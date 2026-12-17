import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Appearance (docs/03 `ui.themeMode`, P8-07): System, Dark or
/// Light. The video player stays dark in every mode.
class AppearanceSettingsSection extends ConsumerWidget {
  const AppearanceSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsControllerProvider).value;
    if (settings == null) return const SizedBox.shrink();
    final controller = ref.read(appSettingsControllerProvider.notifier);
    final colors = context.lume;
    return Padding(
      padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionTitle(l10n.settingsAppearance),
          const SizedBox(height: LumeSpacing.sm),
          Container(
            padding: const EdgeInsets.all(LumeSpacing.lg),
            decoration: BoxDecoration(
              color: colors.tile,
              borderRadius: BorderRadius.circular(LumeRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.settingsTheme,
                  style: LumeType.body.copyWith(color: colors.textPrimary),
                ),
                Text(
                  l10n.settingsThemeHint,
                  style: LumeType.caption.copyWith(color: colors.textSecondary),
                ),
                const SizedBox(height: LumeSpacing.md),
                SegmentedButton<String>(
                  key: const ValueKey('theme-mode'),
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: 'system',
                      label: Text(l10n.settingsThemeSystem),
                    ),
                    ButtonSegment(
                      value: 'dark',
                      label: Text(l10n.settingsThemeDark),
                    ),
                    ButtonSegment(
                      value: 'light',
                      label: Text(l10n.settingsThemeLight),
                    ),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (choice) =>
                      unawaited(controller.setThemeMode(choice.single)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
