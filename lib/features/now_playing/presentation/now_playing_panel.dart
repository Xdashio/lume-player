import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart' show Track;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:lume/features/now_playing/presentation/lyrics_tab.dart';
import 'package:lume/features/queue/presentation/clear_queue.dart';
import 'package:lume/features/queue/presentation/queue_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The stage of Now Playing (docs/07, D-16): Lyrics and Queue tabs over
/// large lyrics or the queue, straight on the cover's colours with no card.
class NowPlayingPanel extends ConsumerWidget {
  const NowPlayingPanel({required this.track, required this.music, super.key});

  final Track track;
  final MusicPlayback music;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tab = ref.watch(nowPlayingTabProvider);
    final select = ref.read(nowPlayingTabProvider.notifier).select;

    // On a wide window the stage keeps a reading width on the left, so
    // queue rows and their buttons don't stretch across it (UX-07).
    return Align(
      alignment: Alignment.topLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: LumeNowPlaying.stageMax),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Fixed height, level with the close button, so Clear coming and
            // going doesn't move the tabs.
            SizedBox(
              height: LumeNowPlaying.topBar,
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
                  if (tab == NowPlayingTab.queue) ...[
                    SaveQueueButton(music: music),
                    TextButton(
                      onPressed: music.tracks.length > 1
                          ? () => unawaited(clearQueue(context, ref))
                          : null,
                      style: TextButton.styleFrom(
                        foregroundColor: context.lume.textPrimary,
                        disabledForegroundColor: context.lume.textTertiary,
                        textStyle: LumeType.bodyStrong,
                      ),
                      child: Text(l10n.queueClear),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: switch (tab) {
                NowPlayingTab.lyrics => _SoftTop(
                  child: LyricsTab(
                    key: ValueKey(track.id),
                    track: track,
                    stage: true,
                  ),
                ),
                NowPlayingTab.queue => Padding(
                  // Headings level with the tab names, like the lyrics.
                  padding: const EdgeInsets.only(
                    left: LumeSpacing.md,
                    top: LumeSpacing.md,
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

/// Lines scrolling up under the tabs fade out over the top
/// [LumeNowPlaying.fade] pixels rather than being cut off. The fade is a
/// short gradient that clamps, not one stretched over the whole list.
class _SoftTop extends StatelessWidget {
  const _SoftTop({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (bounds) => ui.Gradient.linear(
      bounds.topLeft,
      bounds.topLeft + const Offset(0, LumeNowPlaying.fade),
      const [Color(0x00000000), Color(0xFF000000)],
    ),
    child: child,
  );
}
