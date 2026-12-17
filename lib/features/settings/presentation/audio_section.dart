import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/features/equalizer/presentation/equalizer_dialog.dart';
import 'package:lume/features/settings/application/settings_actions.dart';
import 'package:lume/features/settings/presentation/language_list.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Audio (docs/07): preferred audio languages and the way to
/// the equalizer (`eq.*`).
class AudioSettingsSection extends ConsumerWidget {
  const AudioSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsControllerProvider).value;
    if (settings == null) return const SizedBox.shrink();
    return SettingsSection(
      title: l10n.settingsAudio,
      children: [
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
          hint: l10n.settingsEqualizerHint,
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
