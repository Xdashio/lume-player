import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart' show Track;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:lume/features/now_playing/presentation/lyrics_tab.dart';
import 'package:lume/features/queue/presentation/queue_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The right side of Now Playing (docs/07): Lyrics and Queue tabs on a
/// dark glass card over the blurred cover.
class NowPlayingPanel extends ConsumerWidget {
  const NowPlayingPanel({required this.track, required this.music, super.key});

  final Track track;
  final MusicPlayback music;

  /// The card's fill: the panel colour at 60%, so the cover shows through.
  /// Built from the panel token (not a fixed colour) so it follows the
  /// theme once there is a light one.
  static Color fillFrom(Color panel) => panel.withValues(alpha: 0.6);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tab = ref.watch(nowPlayingTabProvider);
    final select = ref.read(nowPlayingTabProvider.notifier).select;
    final controller = ref.read(musicPlaybackProvider.notifier);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: fillFrom(context.lume.panel),
        borderRadius: BorderRadius.circular(LumeRadius.lg),
        border: Border.all(color: context.lume.panelBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LumeRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                LumeSpacing.lg,
                LumeSpacing.md,
                LumeSpacing.md,
                LumeSpacing.md,
              ),
              // Fixed height, so Clear coming and going doesn't move the tabs.
              child: SizedBox(
                height: 48,
                child: Row(
                  children: [
                    NowPlayingTabButton(
                      label: l10n.nowPlayingLyricsTab,
                      selected: tab == NowPlayingTab.lyrics,
                      onPressed: () => select(NowPlayingTab.lyrics),
                    ),
                    const SizedBox(width: LumeSpacing.xs),
                    NowPlayingTabButton(
                      label: l10n.nowPlayingQueueTab,
                      selected: tab == NowPlayingTab.queue,
                      onPressed: () => select(NowPlayingTab.queue),
                    ),
                    const Spacer(),
                    if (tab == NowPlayingTab.queue)
                      TextButton(
                        onPressed: music.tracks.length > 1
                            ? () => unawaited(controller.clear())
                            : null,
                        style: TextButton.styleFrom(
                          foregroundColor: context.lume.textPrimary,
                          disabledForegroundColor: context.lume.textTertiary,
                          textStyle: LumeType.bodyStrong,
                        ),
                        child: Text(l10n.queueClear),
                      ),
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: context.lume.divider),
            Expanded(
              child: switch (tab) {
                NowPlayingTab.lyrics => LyricsTab(
                  key: ValueKey(track.id),
                  track: track,
                ),
                NowPlayingTab.queue => Padding(
                  padding: const EdgeInsets.fromLTRB(
                    LumeSpacing.md,
                    LumeSpacing.lg,
                    LumeSpacing.md,
                    0,
                  ),
                  child: QueueList(music: music),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// A tab name: bright with an accent underline when selected. Shared with
/// the right panel (D-07).
class NowPlayingTabButton extends StatelessWidget {
  const NowPlayingTabButton({
    required this.label,
    required this.selected,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: selected
            ? context.lume.textPrimary
            : context.lume.textSecondary,
        textStyle: LumeType.bodyStrong,
        minimumSize: const Size(0, LumeSizes.minHit),
        padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.md),
        shape: const RoundedRectangleBorder(),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? context.lume.accent : const Color(0x00000000),
              width: 2,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: LumeSpacing.xs),
          child: Text(label),
        ),
      ),
    ),
  );
}
