import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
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

/// Settings → Playback (docs/07): hardware decoding. A change is saved
/// and reaches the video playing at once.
class PlaybackSettingsSection extends ConsumerWidget {
  const PlaybackSettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(appSettingsControllerProvider).value;
    if (settings == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionTitle(l10n.settingsPlayback),
          const SizedBox(height: LumeSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(LumeSpacing.lg),
            decoration: BoxDecoration(
              color: LumeColors.tile,
              borderRadius: BorderRadius.circular(LumeRadius.md),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.settingsHwdec,
                  style: LumeType.body.copyWith(color: LumeColors.textPrimary),
                ),
                Text(
                  l10n.settingsHwdecHint,
                  style: LumeType.caption.copyWith(
                    color: LumeColors.textSecondary,
                  ),
                ),
                const SizedBox(height: LumeSpacing.md),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: hwdecFast,
                      label: Text(l10n.settingsHwdecFast),
                    ),
                    ButtonSegment(
                      value: hwdecCompatible,
                      label: Text(l10n.settingsHwdecCompatible),
                    ),
                    ButtonSegment(
                      value: hwdecOff,
                      label: Text(l10n.settingsHwdecOff),
                    ),
                  ],
                  selected: {hwdecChoice(settings.hwdec)},
                  onSelectionChanged: (choice) =>
                      unawaited(_set(ref, choice.single)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _set(WidgetRef ref, String mode) async {
    await ref.read(appSettingsControllerProvider.notifier).setHwdec(mode);
    await ref.read(playerServiceProvider).setHardwareDecoding(mode);
  }
}
