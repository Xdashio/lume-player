import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:lume/features/now_playing/application/right_panel.dart';
import 'package:lume/features/now_playing/presentation/lyrics_tab.dart';
import 'package:lume/features/now_playing/presentation/now_playing_panel.dart';
import 'package:lume/features/queue/presentation/queue_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// The right panel (D-07): Lyrics and Queue tabs beside the page, opened
/// from the mini bar on windows at least [LumeRightPanel.showFrom] wide.
/// Resizable from its left edge; the width is kept in `ui.rightPanelWidth`.
class RightPanel extends ConsumerStatefulWidget {
  const RightPanel({super.key});

  @override
  ConsumerState<RightPanel> createState() => _RightPanelState();
}

class _RightPanelState extends ConsumerState<RightPanel> {
  /// The width while the edge is dragged; saved when the drag ends.
  double? _dragWidth;

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(rightPanelProvider);
    final music = ref.watch(musicPlaybackProvider);
    final track = music.current;
    if (tab == null ||
        track == null ||
        !rightPanelFits(MediaQuery.sizeOf(context).width)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final palette = context.lume;
    final saved = ref.watch(
      appSettingsControllerProvider.select(
        (s) => s.value?.rightPanelWidth ?? LumeRightPanel.width,
      ),
    );
    final width = (_dragWidth ?? saved).clamp(
      LumeRightPanel.minWidth,
      LumeRightPanel.maxWidth,
    );
    final panel = ref.read(rightPanelProvider.notifier);

    return Container(
      key: const Key('right-panel'),
      width: width,
      decoration: BoxDecoration(
        color: palette.chrome,
        border: Border(left: BorderSide(color: palette.divider)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: LumeLayout.toolbarHeight,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      left: LumeSpacing.sm,
                      right: LumeSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        NowPlayingTabButton(
                          key: const Key('right-panel-lyrics'),
                          label: l10n.nowPlayingLyricsTab,
                          selected: tab == NowPlayingTab.lyrics,
                          onPressed: () => panel.open(NowPlayingTab.lyrics),
                        ),
                        NowPlayingTabButton(
                          key: const Key('right-panel-queue'),
                          label: l10n.nowPlayingQueueTab,
                          selected: tab == NowPlayingTab.queue,
                          onPressed: () => panel.open(NowPlayingTab.queue),
                        ),
                        const Spacer(),
                        IconButton(
                          key: const Key('right-panel-close'),
                          tooltip: l10n.rightPanelClose,
                          icon: const Icon(LucideIcons.x, size: 18),
                          color: palette.textSecondary,
                          constraints: const BoxConstraints.tightFor(
                            width: LumeSizes.minHit,
                            height: LumeSizes.minHit,
                          ),
                          padding: EdgeInsets.zero,
                          onPressed: panel.close,
                        ),
                      ],
                    ),
                  ),
                ),
                Divider(height: 1, color: palette.divider),
                Expanded(
                  child: switch (tab) {
                    NowPlayingTab.lyrics => LyricsTab(
                      key: ValueKey(track.id),
                      track: track,
                    ),
                    NowPlayingTab.queue => Padding(
                      padding: const EdgeInsets.fromLTRB(
                        LumeSpacing.sm,
                        LumeSpacing.sm,
                        LumeSpacing.sm,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Clear sits with the list, so the header has
                          // room for the tabs at the narrowest width.
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: music.tracks.length > 1
                                  ? () => unawaited(
                                      ref
                                          .read(musicPlaybackProvider.notifier)
                                          .clear(),
                                    )
                                  : null,
                              style: TextButton.styleFrom(
                                foregroundColor: palette.textPrimary,
                                disabledForegroundColor: palette.textTertiary,
                                textStyle: LumeType.bodyStrong,
                              ),
                              child: Text(l10n.queueClear),
                            ),
                          ),
                          Expanded(child: QueueList(music: music)),
                        ],
                      ),
                    ),
                  },
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            left: 0,
            width: LumeSidebar.resizeHandle,
            child: Semantics(
              label: l10n.rightPanelResize,
              child: MouseRegion(
                cursor: SystemMouseCursors.resizeColumn,
                child: GestureDetector(
                  key: const Key('right-panel-resize'),
                  behavior: HitTestBehavior.opaque,
                  // Dragging left widens the panel.
                  onHorizontalDragUpdate: (details) => setState(
                    () => _dragWidth =
                        ((_dragWidth ?? width) - details.delta.dx).clamp(
                          LumeRightPanel.minWidth,
                          LumeRightPanel.maxWidth,
                        ),
                  ),
                  onHorizontalDragEnd: (_) {
                    final value = _dragWidth;
                    if (value == null) return;
                    unawaited(
                      ref
                          .read(appSettingsControllerProvider.notifier)
                          .setRightPanelWidth(value)
                          .then((_) {
                            if (mounted) setState(() => _dragWidth = null);
                          }),
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
