import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show formatSpeed;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart' show speedSteps;
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// mpv `hwdec` values behind the Hardware decoding choice (docs/04):
/// decode on the graphics chip and draw from there, decode on it and copy
/// each frame back first, or decode on the CPU.
const hwdecFast = 'auto-safe';
const hwdecCompatible = 'auto-copy-safe';
const hwdecOff = 'no';

/// The choice a saved `player.hwdec` shows as; values set some other way
/// (an older build saved `auto`) show as Fast.
String hwdecChoice(String saved) => switch (saved) {
  hwdecCompatible || hwdecOff => saved,
  _ => hwdecFast,
};

/// Seek steps Settings offers, in seconds (`player.seekStepS`).
const seekSteps = [5, 10, 15, 30];

/// Settings → Playback (docs/07): hardware decoding, seek step, resume,
/// default speed, and how to open files with Lume. Hardware decoding
/// reaches the video playing at once; the rest apply to the next key
/// press or the next video.
class PlaybackSettingsSection extends ConsumerWidget {
  const PlaybackSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsControllerProvider).value;
    if (settings == null) return const SizedBox.shrink();
    final controller = ref.read(appSettingsControllerProvider.notifier);
    return SettingsSection(
      title: l10n.settingsPlayback,
      children: [
        SettingsBlock(
          title: l10n.settingsHwdec,
          hint: l10n.settingsHwdecHint,
          child: SettingsSegments<String>(
            values: const [hwdecFast, hwdecCompatible, hwdecOff],
            labels: [
              l10n.settingsHwdecFast,
              l10n.settingsHwdecCompatible,
              l10n.settingsHwdecOff,
            ],
            selected: hwdecChoice(settings.hwdec),
            onChanged: (mode) => unawaited(_setHwdec(ref, mode)),
          ),
        ),
        SettingsBlock(
          title: l10n.settingsSeekStep,
          child: SettingsSegments<int>(
            values: seekSteps,
            labels: [for (final s in seekSteps) l10n.settingsSeconds(s)],
            // A step saved some other way shows the nearest one offered.
            selected: _nearest(settings.seekStepS),
            onChanged: (s) => unawaited(controller.setSeekStepS(s)),
          ),
        ),
        SettingsBlock(
          title: l10n.settingsResume,
          child: SettingsSegments<String>(
            values: const ['ask', 'always', 'never'],
            labels: [
              l10n.settingsResumeAsk,
              l10n.settingsResumeAlways,
              l10n.settingsResumeNever,
            ],
            selected: settings.resume,
            onChanged: (value) => unawaited(controller.setResume(value)),
          ),
        ),
        SettingsRow(
          title: l10n.settingsDefaultSpeed,
          trailing: SettingsDropdown<double>(
            key: const Key('settings-default-speed'),
            values: speedSteps,
            label: (speed) => '${formatSpeed(speed)}×',
            selected: settings.defaultSpeed,
            semanticLabel: l10n.settingsDefaultSpeed,
            onChanged: (speed) => unawaited(controller.setDefaultSpeed(speed)),
          ),
        ),
        // General had only this line; it lives here now (UX-11).
        SettingsLabel(
          title: l10n.settingsOpenWith,
          hint: l10n.settingsOpenWithHint,
        ),
      ],
    );
  }

  int _nearest(int seconds) => seekSteps.reduce(
    (a, b) => (a - seconds).abs() <= (b - seconds).abs() ? a : b,
  );

  Future<void> _setHwdec(WidgetRef ref, String mode) async {
    await ref.read(appSettingsControllerProvider.notifier).setHwdec(mode);
    await ref.read(playerServiceProvider).setHardwareDecoding(mode);
  }
}
