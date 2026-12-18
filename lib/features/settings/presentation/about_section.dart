import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/app_info.dart';
import 'package:lume/core/link_opener.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/settings/application/settings_actions.dart';
import 'package:lume/features/settings/presentation/confirm_dialog.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/features/settings/presentation/shortcuts_dialog.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Appearance & about → About (docs/07, UX-11): version, the
/// releases page, keyboard shortcuts, licenses (Dart packages plus the
/// bundled programs from THIRD_PARTY_NOTICES.md), the GitHub page and the
/// log folder.
class AboutSettingsSection extends ConsumerWidget {
  const AboutSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(settingsActionsProvider);
    return SettingsSection(
      title: l10n.settingsAbout,
      group: true,
      children: [
        Row(
          children: [
            Expanded(
              child: SettingsLabel(
                title: l10n.appTitle,
                hint: l10n.settingsVersion(appVersion),
              ),
            ),
            OutlinedButton.icon(
              key: const Key('settings-source'),
              onPressed: () =>
                  unawaited(_open(context, actions.openSourceCode)),
              icon: const Icon(LumeIcons.externalLink, size: 16),
              label: Text(l10n.settingsSourceCode),
            ),
          ],
        ),
        SettingsRow(
          title: l10n.settingsUpdates,
          hint: l10n.settingsUpdatesHint,
          trailing: OutlinedButton.icon(
            key: const Key('settings-updates'),
            onPressed: () => unawaited(_open(context, actions.openReleases)),
            icon: const Icon(LumeIcons.externalLink, size: 16),
            label: Text(l10n.settingsCheckUpdates),
          ),
        ),
        SettingsRow(
          title: l10n.settingsShortcuts,
          trailing: OutlinedButton(
            key: const Key('settings-shortcuts'),
            onPressed: () => unawaited(showShortcutsDialog(context)),
            child: Text(l10n.settingsShortcutsShow),
          ),
        ),
        SettingsRow(
          title: l10n.settingsLicenses,
          trailing: OutlinedButton(
            key: const Key('settings-licenses'),
            onPressed: () => showLicensePage(
              context: context,
              applicationName: l10n.appTitle,
              applicationVersion: appVersion,
              applicationLegalese: lumeSourceUrl,
            ),
            child: Text(l10n.settingsViewLicenses),
          ),
        ),
        SettingsRow(
          title: l10n.settingsLogFiles,
          trailing: OutlinedButton.icon(
            key: const Key('settings-logs'),
            onPressed: () => unawaited(_open(context, actions.openLogFolder)),
            icon: const Icon(LumeIcons.folderOpen, size: 16),
            label: Text(l10n.settingsOpenLogs),
          ),
        ),
        const ResetSettingsButton(),
      ],
    );
  }

  Future<void> _open(BuildContext context, Future<bool> Function() open) async {
    final message = AppLocalizations.of(context).settingsCouldNotOpen;
    final opened = await open();
    if (!opened && context.mounted) {
      unawaited(showToast(context, message));
    }
  }
}

/// The page's last row (UX-11): "Reset all settings", saying what stays,
/// and asked first.
class ResetSettingsButton extends ConsumerWidget {
  const ResetSettingsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SettingsRow(
      title: l10n.settingsResetAll,
      hint: l10n.settingsResetAllHint,
      trailing: OutlinedButton.icon(
        key: const Key('settings-reset'),
        onPressed: () => unawaited(_reset(context, ref)),
        icon: const Icon(LumeIcons.rotateCcw, size: 16),
        label: Text(l10n.settingsResetShort),
      ),
    );
  }

  Future<void> _reset(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showSettingsConfirm(
      context,
      title: l10n.settingsResetTitle,
      body: l10n.settingsResetBody,
      confirmLabel: l10n.settingsResetAll,
    );
    if (!(ok ?? false)) return;
    final result = await ref.read(settingsActionsProvider).resetToDefaults();
    if (!context.mounted) return;
    unawaited(
      showToast(
        context,
        result.isFailure ? l10n.settingsResetFailed : l10n.settingsResetDone,
      ),
    );
  }
}
