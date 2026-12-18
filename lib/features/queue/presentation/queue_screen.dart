import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/core/widgets/tag_style.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/library_cards.dart';
import 'package:lume/features/music_library/presentation/mini_bar.dart'
    show musicProgress;
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/music_library/presentation/song_actions.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/features/queue/presentation/clear_queue.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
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
      body: PageFrame(
        subPage: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(
              title: l10n.queueTitle,
              actions: [
                _ModeButton(
                  tooltip: music.shuffle
                      ? l10n.queueShuffleOn
                      : l10n.queueShuffleOff,
                  icon: LumeIcons.shuffle,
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
                      ? LumeIcons.repeat1
                      : LumeIcons.repeat,
                  on: music.repeat != QueueRepeat.off,
                  onPressed: () => unawaited(controller.cycleRepeat()),
                ),
                const SizedBox(width: LumeSpacing.md),
                SaveQueueButton(music: music),
                TextButton(
                  onPressed: music.tracks.length > 1
                      ? () => unawaited(clearQueue(context, ref))
                      : null,
                  style: TextButton.styleFrom(
                    foregroundColor: context.lume.textPrimary,
                    textStyle: LumeType.bodyStrong,
                  ),
                  child: Text(l10n.queueClear),
                ),
              ],
            ),
            const SizedBox(height: LumeLayout.headerGap),
            if (current == null)
              Expanded(
                child: MusicEmptyState(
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
        SectionTitle(
          l10n.queueUpNext,
          detail: music.upNextCount == 0 ? null : _UpNextSummary(music),
        ),
        Expanded(child: _UpNext(music: music)),
      ],
    );
  }
}

/// How long the queue still plays: the rest of the song playing now and
/// every song up next (UX-07).
Duration queueTimeLeft(MusicPlayback music, Duration position) {
  final current = music.current;
  if (current == null) return Duration.zero;
  var ms = (current.durationMs - position.inMilliseconds).clamp(
    0,
    current.durationMs,
  );
  for (var i = music.index + 1; i < music.tracks.length; i++) {
    ms += music.tracks[i].durationMs;
  }
  return Duration(milliseconds: ms);
}

/// "12 songs · 41 min left" after "Up next".
class _UpNextSummary extends ConsumerWidget {
  const _UpNextSummary(this.music);

  final MusicPlayback music;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    int minutesAt(Duration position) =>
        (queueTimeLeft(music, position).inSeconds / 60).ceil();
    // Whole minutes only, so the line doesn't rebuild with every tick.
    // The player is only asked while it holds this song.
    final minutes = music.loaded
        ? ref.watch(
            playerControllerProvider.select(
              (player) => minutesAt(musicProgress(music, player).position),
            ),
          )
        : minutesAt(music.resumeAt ?? Duration.zero);
    final left = minutes >= 60
        ? l10n.recentHoursLeft(minutes ~/ 60, minutes % 60)
        : l10n.recentMinutesLeft(minutes);
    return Text('${l10n.musicSongCount(music.upNextCount)} · $left');
  }
}

/// Save as playlist: asks for a name and makes a playlist of the song
/// playing and every song up next (UX-07).
class SaveQueueButton extends ConsumerWidget {
  const SaveQueueButton({required this.music, super.key});

  final MusicPlayback music;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final songs = music.current == null
        ? const <Track>[]
        : music.tracks.sublist(music.index);
    return TextButton(
      key: const ValueKey('queue-save-playlist'),
      onPressed: songs.isEmpty
          ? null
          : () => unawaited(addSongsToNewPlaylist(context, ref, songs)),
      style: TextButton.styleFrom(
        foregroundColor: context.lume.textPrimary,
        disabledForegroundColor: context.lume.textTertiary,
        textStyle: LumeType.bodyStrong,
      ),
      child: Text(l10n.queueSaveAsPlaylist),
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
      key: const PageStorageKey('queue'),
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

/// One song in the queue: a drag handle (up next), a small cover, title
/// over artist, length, and a remove button on hover.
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
  /// The small cover beside each song (UX-07).
  static const _coverSize = 36.0;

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
        widget.playing ? LumeIcons.audioLines : LumeIcons.pause,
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
              LumeIcons.gripVertical,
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
                  const SizedBox(width: LumeSpacing.sm),
                  AlbumArt(
                    artHash: track.artHash,
                    seed: albumArtSeed(track.album, track.albumArtist),
                    size: _coverSize,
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
                            icon: const Icon(LumeIcons.x),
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
