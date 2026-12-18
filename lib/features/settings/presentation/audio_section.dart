import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_select.dart';
import 'package:lume/features/equalizer/presentation/equalizer_dialog.dart';
import 'package:lume/features/settings/application/settings_actions.dart';
import 'package:lume/features/settings/presentation/language_list.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_service.dart' show AudioDevice;
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Audio & music (docs/07, UX-11): the output device
/// (`audio.device`), preferred audio languages and the way to the
/// equalizer (`eq.*`). Music's own settings follow as a group.
class AudioSettingsSection extends ConsumerWidget {
  const AudioSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsControllerProvider).value;
    if (settings == null) return const SizedBox.shrink();
    return SettingsSection(
      title: l10n.settingsAudioMusic,
      children: [
        SettingsBlock(
          title: l10n.settingsOutput,
          hint: l10n.settingsOutputHint,
          child: _OutputSelect(saved: settings.audioDevice),
        ),
        SettingsBlock(
          title: l10n.settingsAudioLangs,
          hint: l10n.settingsLangsHint,
          child: LanguageList(
            key: const Key('settings-audio-langs'),
            codes: settings.audioPreferredLangs,
            onChanged: (codes) => unawaited(
              ref.read(settingsActionsProvider).setAudioLanguages(codes),
            ),
          ),
        ),
        SettingsRow(
          title: l10n.equalizerTitle,
          trailing: OutlinedButton(
            key: const Key('settings-open-eq'),
            onPressed: () => unawaited(showEqualizerDialog(context)),
            child: Text(l10n.settingsOpenEqualizer),
          ),
        ),
      ],
    );
  }
}

/// The output device field: System default, then each output mpv lists.
/// A saved output that isn't there now stays in the list, marked.
class _OutputSelect extends ConsumerWidget {
  const _OutputSelect({required this.saved});

  final String saved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final listed = ref.watch(audioDevicesProvider).value ?? const [];
    final devices = outputChoices(listed, saved);
    String label(String name) {
      if (name == 'auto') return l10n.settingsOutputDefault;
      final device = listed.where((d) => d.name == name).firstOrNull;
      return device?.description ?? l10n.settingsOutputGone(name);
    }

    return LumeSelect<String>(
      key: const Key('settings-output'),
      values: devices,
      label: label,
      selected: saved,
      semanticLabel: l10n.settingsOutput,
      width: LumeSizes.settingsOutputSelect,
      onChanged: (name) =>
          unawaited(ref.read(settingsActionsProvider).setAudioDevice(name)),
    );
  }
}

/// The names the output field offers: `auto`, the [listed] outputs, and
/// [saved] at the end when it isn't among them.
List<String> outputChoices(List<AudioDevice> listed, String saved) => [
  'auto',
  for (final d in listed)
    if (d.name != 'auto') d.name,
  if (saved != 'auto' && !listed.any((d) => d.name == saved)) saved,
];
