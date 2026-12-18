import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Audio & music → Music (docs/03 `music.*`): ReplayGain loudness and gapless
/// playback. Changes reach the player at once. Shows nothing until the
/// settings have loaded.
class MusicSettingsSection extends ConsumerWidget {
  const MusicSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsControllerProvider).value;
    if (settings == null) return const SizedBox.shrink();
    final controller = ref.read(appSettingsControllerProvider.notifier);
    return SettingsSection(
      title: l10n.settingsMusic,
      group: true,
      children: [
        SettingsBlock(
          title: l10n.settingsReplayGain,
          hint: l10n.settingsReplayGainHint,
          child: SettingsSegments<String>(
            values: const ['off', 'track', 'album'],
            labels: [
              l10n.settingsReplayGainOff,
              l10n.settingsReplayGainTrack,
              l10n.settingsReplayGainAlbum,
            ],
            selected: settings.musicReplayGain,
            onChanged: (value) =>
                unawaited(controller.setMusicReplayGain(value)),
          ),
        ),
        SettingsRow(
          title: l10n.settingsGapless,
          hint: l10n.settingsGaplessHint,
          trailing: Switch(
            value: settings.musicGapless,
            onChanged: (on) =>
                unawaited(controller.setMusicGapless(enabled: on)),
          ),
        ),
      ],
    );
  }
}
