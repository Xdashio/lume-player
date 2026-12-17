import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/features/settings/application/settings_actions.dart';
import 'package:lume/features/settings/presentation/language_list.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Subtitles (docs/07): show on open, sidecar files, preferred
/// languages and the subtitle look (changed in the player's panel; here
/// it can go back to the default).
class SubtitleSettingsSection extends ConsumerWidget {
  const SubtitleSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsControllerProvider).value;
    if (settings == null) return const SizedBox.shrink();
    final controller = ref.read(appSettingsControllerProvider.notifier);
    final actions = ref.read(settingsActionsProvider);
    return SettingsSection(
      title: l10n.settingsSubtitles,
      children: [
        SettingsRow(
          title: l10n.settingsShowSubtitles,
          hint: l10n.settingsShowSubtitlesHint,
          trailing: Switch(
            key: const Key('settings-show-subs'),
            value: settings.subsEnabled,
            onChanged: (on) => unawaited(actions.setShowSubtitles(enabled: on)),
          ),
        ),
        SettingsRow(
          title: l10n.settingsSidecar,
          hint: l10n.settingsSidecarHint,
          trailing: Switch(
            key: const Key('settings-sidecar'),
            value: settings.subsAutoLoadSidecar,
            onChanged: (on) =>
                unawaited(actions.setSidecarSubtitles(enabled: on)),
          ),
        ),
        SettingsBlock(
          title: l10n.settingsSubtitleLangs,
          hint: l10n.settingsLangsHint,
          child: LanguageList(
            key: const Key('settings-sub-langs'),
            codes: settings.subsPreferredLangs,
            onChanged: (codes) =>
                unawaited(actions.setSubtitleLanguages(codes)),
          ),
        ),
        SettingsRow(
          title: l10n.settingsSubtitleStyle,
          hint: l10n.settingsSubtitleStyleHint,
          trailing: OutlinedButton(
            key: const Key('settings-reset-style'),
            onPressed: settings.subsStyle == const SubtitleStyleSetting()
                ? null
                : () => unawaited(
                    controller.setSubsStyle(const SubtitleStyleSetting()),
                  ),
            child: Text(l10n.settingsResetStyle),
          ),
        ),
      ],
    );
  }
}
