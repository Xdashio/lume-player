import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Appearance & about (docs/03 `ui.themeMode`, P8-07, UX-11): System, Dark or
/// Light. The video player stays dark in every mode.
class AppearanceSettingsSection extends ConsumerWidget {
  const AppearanceSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsControllerProvider).value;
    if (settings == null) return const SizedBox.shrink();
    final controller = ref.read(appSettingsControllerProvider.notifier);
    return SettingsSection(
      title: l10n.settingsAppearanceAbout,
      children: [
        SettingsBlock(
          title: l10n.settingsTheme,
          hint: l10n.settingsThemeHint,
          child: SegmentedButton<String>(
            key: const ValueKey('theme-mode'),
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 'system',
                label: Text(l10n.settingsThemeSystem),
              ),
              ButtonSegment(value: 'dark', label: Text(l10n.settingsThemeDark)),
              ButtonSegment(
                value: 'light',
                label: Text(l10n.settingsThemeLight),
              ),
            ],
            selected: {settings.themeMode},
            onSelectionChanged: (choice) =>
                unawaited(controller.setThemeMode(choice.single)),
          ),
        ),
      ],
    );
  }
}
