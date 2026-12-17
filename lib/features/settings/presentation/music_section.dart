import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Music (docs/03 `music.*`): ReplayGain loudness and gapless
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
    return Padding(
      padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsSectionTitle(l10n.settingsMusic),
          const SizedBox(height: LumeSpacing.sm),
          _card(l10n, settings, controller),
        ],
      ),
    );
  }

  Widget _card(
    AppLocalizations l10n,
    AppSettings settings,
    AppSettingsController controller,
  ) {
    return Container(
      padding: const EdgeInsets.all(LumeSpacing.lg),
      decoration: BoxDecoration(
        color: LumeColors.tile,
        borderRadius: BorderRadius.circular(LumeRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Label(
            title: l10n.settingsReplayGain,
            hint: l10n.settingsReplayGainHint,
          ),
          const SizedBox(height: LumeSpacing.md),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(
                value: 'off',
                label: Text(l10n.settingsReplayGainOff),
              ),
              ButtonSegment(
                value: 'track',
                label: Text(l10n.settingsReplayGainTrack),
              ),
              ButtonSegment(
                value: 'album',
                label: Text(l10n.settingsReplayGainAlbum),
              ),
            ],
            selected: {settings.musicReplayGain},
            onSelectionChanged: (choice) =>
                unawaited(controller.setMusicReplayGain(choice.single)),
          ),
          const SizedBox(height: LumeSpacing.lg),
          const Divider(height: 1, color: LumeColors.divider),
          const SizedBox(height: LumeSpacing.lg),
          // One node, so a screen reader reads the switch with its name.
          MergeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: _Label(
                    title: l10n.settingsGapless,
                    hint: l10n.settingsGaplessHint,
                  ),
                ),
                Switch(
                  value: settings.musicGapless,
                  onChanged: (on) =>
                      unawaited(controller.setMusicGapless(enabled: on)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({required this.title, required this.hint});

  final String title;
  final String hint;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: LumeType.body.copyWith(color: LumeColors.textPrimary)),
      Text(
        hint,
        style: LumeType.caption.copyWith(color: LumeColors.textSecondary),
      ),
    ],
  );
}
