import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/tag_style.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/library_cards.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The queue (docs/01 — M3; docs/07 — Queue): the song playing now, then
/// "Up next" to drag into order, remove from, or clear. Shuffle and
/// repeat sit in the header. Now Playing shows the same [QueueList] in
/// its Queue tab.
class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final music = ref.watch(musicPlaybackProvider);
    final controller = ref.read(musicPlaybackProvider.notifier);
    final current = music.current;
    return Scaffold(
      body: Padding(
        padding: const EdgeInsets.fromLTRB(
          LumeSpacing.xxxl,
          LumeSpacing.lg,
          LumeSpacing.xxxl,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: l10n.musicBack,
                  color: context.lume.textSecondary,
                  icon: const Icon(LucideIcons.arrowLeft, size: 20),
                  onPressed: () =>
                      context.canPop() ? context.pop() : context.go('/music'),
                ),
                const SizedBox(width: LumeSpacing.sm),
                Expanded(
                  child: Text(
                    l10n.queueTitle,
                    style: LumeType.titleL.copyWith(
                      color: context.lume.textPrimary,
                    ),
                  ),
                ),
                _ModeButton(
                  tooltip: music.shuffle
                      ? l10n.queueShuffleOn
                      : l10n.queueShuffleOff,
                  icon: LucideIcons.shuffle,
                  on: music.shuffle,
                  onPressed: () => unawaited(controller.toggleShuffle()),
                ),
                const SizedBox(width: LumeSpacing.xs),
                _ModeButton(
                  tooltip: switch (music.repeat) {
                    QueueRepeat.off => l10n.queueRepeatOff,
                    QueueRepeat.all => l10n.queueRepeatAll,
                    QueueRepeat.one => l10n.queueRepeatOne,
                  },
                  icon: music.repeat == QueueRepeat.one
                      ? LucideIcons.repeat1
                      : LucideIcons.repeat,
                  on: music.repeat != QueueRepeat.off,
                  onPressed: () => unawaited(controller.cycleRepeat()),
                ),
                const SizedBox(width: LumeSpacing.md),
                TextButton(
                  onPressed: music.tracks.length > 1
                      ? () => unawaited(controller.clear())
                      : null,
                  style: TextButton.styleFrom(
                    foregroundColor: context.lume.textPrimary,
                    textStyle: LumeType.bodyStrong,
                  ),
                  child: Text(l10n.queueClear),
                ),
              ],
            ),
            const SizedBox(height: LumeSpacing.xl),
            if (current == null)
              Expanded(
                child: MusicEmptyState(
                  icon: LucideIcons.listMusic,
                  title: l10n.queueEmpty,
                  body: l10n.queueEmptyHint,
                ),
              )
            else
              Expanded(child: QueueList(music: music)),
          ],
        ),
      ),
    );
  }
}

/// The song playing now, then "Up next" to drag into order or remove
/// from. Used by the queue page and Now Playing's Queue tab (P7-03); the
/// rows are see-through, so it sits on any background.
class QueueList extends ConsumerWidget {
  const QueueList({required this.music, super.key});

  final MusicPlayback music;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(musicPlaybackProvider.notifier);
    final current = music.current;
    if (current == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l10n.queueNowPlaying),
        _QueueRow(
          track: current,
          current: true,
          playing: music.loaded && music.playing,
          onTap: () => unawaited(controller.toggle()),
        ),
        const SizedBox(height: LumeSpacing.xxl),
        SectionTitle(l10n.queueUpNext),
        Expanded(child: _UpNext(music: music)),
      ],
    );
  }
}

/// The songs after the current one, in an order to drag.
class _UpNext extends ConsumerWidget {
  const _UpNext({required this.music});

  final MusicPlayback music;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(musicPlaybackProvider.notifier);
    final first = music.index + 1;
    final count = music.upNextCount;
    if (count == 0) {
      return Align(
        alignment: Alignment.topLeft,
        child: Text(
          l10n.queueNothingNext,
          style: LumeType.body.copyWith(color: context.lume.textTertiary),
        ),
      );
    }
    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
      itemCount: count,
      // The row being dragged gets its own solid card, so it hides the
      // rows it passes over whatever the background.
      proxyDecorator: (child, index, animation) => AnimatedBuilder(
        animation: animation,
        builder: (context, child) => Material(
          color: context.lume.tile,
          elevation: 6 * animation.value,
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          child: child,
        ),
        child: child,
      ),
      onReorderItem: (from, to) =>
          unawaited(controller.move(first + from, first + to)),
      itemBuilder: (context, i) {
        final at = first + i;
        return _QueueRow(
          key: ValueKey(music.keys[at]),
          track: music.tracks[at],
          dragIndex: i,
          onTap: () => unawaited(controller.playAt(at)),
          onRemove: () => unawaited(controller.remove(at)),
        );
      },
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.tooltip,
    required this.icon,
    required this.on,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final bool on;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: on,
      child: IconButton(
        tooltip: tooltip,
        isSelected: on,
        color: on ? context.lume.accent : context.lume.textSecondary,
        style: IconButton.styleFrom(
          backgroundColor: on ? context.lume.accentMuted : null,
        ),
        icon: Icon(icon, size: 18),
        onPressed: onPressed,
      ),
    );
  }
}

/// One song in the queue: a drag handle (up next), title over artist,
/// length, and a remove button on hover.
class _QueueRow extends StatefulWidget {
  const _QueueRow({
    required this.track,
    required this.onTap,
    this.current = false,
    this.playing = false,
    this.dragIndex,
    this.onRemove,
    super.key,
  });

  final Track track;
  final bool current;
  final bool playing;

  /// The row's place for dragging; null for the song playing now.
  final int? dragIndex;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  @override
  State<_QueueRow> createState() => _QueueRowState();
}

class _QueueRowState extends State<_QueueRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final track = widget.track;
    final dragIndex = widget.dragIndex;
    final remove = widget.onRemove;
    final Widget lead;
    if (widget.current) {
      lead = Icon(
        widget.playing ? LucideIcons.audioLines : LucideIcons.pause,
        size: 16,
        color: context.lume.accent,
      );
    } else if (dragIndex != null) {
      lead = ReorderableDragStartListener(
        index: dragIndex,
        child: Tooltip(
          message: l10n.queueDrag,
          child: MouseRegion(
            cursor: SystemMouseCursors.grab,
            child: Icon(
              LucideIcons.gripVertical,
              size: 16,
              color: context.lume.textTertiary,
            ),
          ),
        ),
      );
    } else {
      lead = const SizedBox.shrink();
    }
    return Semantics(
      label:
          '${track.title}, ${track.artist}, ${trackLength(track.durationMs)}',
      button: true,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: FocusTapTarget(
          onActivate: widget.onTap,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onTap,
            child: Container(
              height: LumeSizes.trackRow,
              padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
              decoration: BoxDecoration(
                color: _hover ? context.lume.controlHover : null,
                borderRadius: BorderRadius.circular(LumeRadius.sm),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: LumeSizes.trackNumber,
                    child: Center(child: lead),
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LumeType.body.copyWith(
                            color: widget.current
                                ? context.lume.accent
                                : context.lume.textPrimary,
                          ),
                        ),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: track.artist,
                                style: TextStyle(
                                  color: tagColor(
                                    track.artist,
                                    context.lume.textSecondary,
                                  ),
                                ),
                              ),
                              const TextSpan(text: ' · '),
                              TextSpan(
                                text: track.album,
                                style: TextStyle(
                                  color: tagColor(
                                    track.album,
                                    context.lume.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LumeType.caption.copyWith(
                            color: context.lume.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: LumeSizes.trackDuration,
                    child: Text(
                      trackLength(track.durationMs),
                      textAlign: TextAlign.right,
                      style: LumeType.mono.copyWith(
                        color: context.lume.textSecondary,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: LumeSizes.minHit,
                    child: _hover && remove != null
                        ? IconButton(
                            tooltip: l10n.queueRemove,
                            padding: EdgeInsets.zero,
                            iconSize: 16,
                            color: context.lume.textSecondary,
                            icon: const Icon(LucideIcons.x),
                            onPressed: remove,
                          )
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
