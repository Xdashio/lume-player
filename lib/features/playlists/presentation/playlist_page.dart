import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/playlists/presentation/playlist_menu.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A playlist's page (docs/07 · Playlists): its name, song count and
/// length, Play and Shuffle, the playlist menu, then its songs to drag
/// into order or take out.
class PlaylistPage extends ConsumerStatefulWidget {
  const PlaylistPage({required this.playlistId, super.key});

  final int playlistId;

  @override
  ConsumerState<PlaylistPage> createState() => _PlaylistPageState();
}

class _PlaylistPageState extends ConsumerState<PlaylistPage> {
  /// The order after a drag, shown until the database answers with it,
  /// so the row doesn't jump back for a frame.
  List<PlaylistTrack>? _dragged;

  int get _id => widget.playlistId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(playlistTracksProvider(_id), (_, _) {
      if (_dragged != null) setState(() => _dragged = null);
    });
    final playlist = ref.watch(playlistProvider(_id));
    final items =
        _dragged ?? ref.watch(playlistTracksProvider(_id)).value ?? const [];
    if (!playlist.hasValue) return const _Frame(children: []);
    final current = playlist.requireValue;
    if (current == null) {
      return _Frame(
        children: [
          const SizedBox(height: LumeSpacing.xxxl),
          MusicEmptyState(
            icon: LumeIcons.listMusic,
            title: l10n.musicPlaylistGone,
          ),
        ],
      );
    }
    final tracks = [for (final item in items) item.track];
    final durationMs = tracks.fold(0, (sum, t) => sum + t.durationMs);
    return _Frame(
      children: [
        _Header(
          name: current.name,
          id: _id,
          facts: [
            l10n.musicSongCount(tracks.length),
            trackLength(durationMs),
          ].join(' · '),
          tracks: tracks,
        ),
        const SizedBox(height: LumeSpacing.xxl),
        Expanded(
          child: items.isEmpty
              ? MusicEmptyState(
                  icon: LumeIcons.music,
                  title: l10n.musicPlaylistEmpty,
                  body: l10n.musicPlaylistEmptyBody,
                )
              : ReorderableListView.builder(
                  key: PageStorageKey('playlist-$_id'),
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
                  itemCount: items.length,
                  onReorderItem: (from, to) => _move(items, from, to),
                  itemBuilder: (context, index) => _ItemRow(
                    key: ValueKey(items[index].itemId),
                    track: items[index].track,
                    index: index,
                    onPlay: () => _play(tracks, index),
                    onRemove: () => _remove(items[index].itemId),
                  ),
                ),
        ),
      ],
    );
  }

  void _move(List<PlaylistTrack> items, int from, int to) {
    if (from == to) return;
    // `to` already counts the row as taken out (onReorderItem).
    final moved = [...items];
    moved.insert(to, moved.removeAt(from));
    setState(() => _dragged = moved);
    unawaited(_save(moved));
  }

  Future<void> _save(List<PlaylistTrack> order) async {
    final saved = await ref.read(playlistActionsProvider.notifier).reorder(
      _id,
      [for (final item in order) item.itemId],
    );
    if (saved.isSuccess || !mounted) return;
    setState(() => _dragged = null);
    unawaited(
      showToast(context, AppLocalizations.of(context).musicPlaylistFailed),
    );
  }

  Future<void> _remove(int itemId) async {
    final l10n = AppLocalizations.of(context);
    final removed = await ref
        .read(playlistActionsProvider.notifier)
        .removeTrack(_id, itemId);
    if (!mounted) return;
    unawaited(
      showToast(
        context,
        removed.isSuccess
            ? l10n.musicRemovedFromPlaylist
            : l10n.musicPlaylistFailed,
      ),
    );
  }

  void _play(List<Track> tracks, int index) => unawaited(
    ref.read(musicPlaybackProvider.notifier).play(tracks, index: index),
  );
}

/// The page around the header and list, with a back button.
class _Frame extends StatelessWidget {
  const _Frame({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageFrame(
        subPage: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [...children],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({
    required this.name,
    required this.id,
    required this.facts,
    required this.tracks,
  });

  final String name;
  final int id;
  final String facts;

  /// The songs Play and Shuffle play, in the playlist's order.
  final List<Track> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final music = ref.read(musicPlaybackProvider.notifier);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        CoverMosaic(
          key: const Key('playlist-art'),
          artHashes: playlistCovers(tracks),
          size: LumeSizes.detailArt,
          radius: LumeRadius.md,
          fallback: PlaceholderArt(
            seed: albumArtSeed(name, ''),
            size: LumeSizes.detailArt,
          ),
        ),
        const SizedBox(width: LumeSpacing.xxl),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.musicTabPlaylists,
                style: LumeType.caption.copyWith(
                  color: context.lume.textTertiary,
                ),
              ),
              const SizedBox(height: LumeSpacing.xs),
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: LumeType.titleL.copyWith(
                  color: context.lume.textPrimary,
                ),
              ),
              const SizedBox(height: LumeSpacing.sm),
              Text(
                facts,
                style: LumeType.caption.copyWith(
                  color: context.lume.textSecondary,
                ),
              ),
              const SizedBox(height: LumeSpacing.lg),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: tracks.isEmpty
                        ? null
                        : () => unawaited(music.play(tracks)),
                    icon: const Icon(LumeIcons.play, size: 18),
                    label: Text(l10n.musicPlay),
                    // The one amber button: Play (D-02).
                    style: FilledButton.styleFrom(
                      backgroundColor: context.lume.accent,
                      foregroundColor: context.lume.onAccent,
                    ),
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  OutlinedButton.icon(
                    onPressed: tracks.isEmpty
                        ? null
                        : () => unawaited(music.play(tracks, shuffle: true)),
                    icon: const Icon(LumeIcons.shuffle, size: 18),
                    label: Text(l10n.musicShuffle),
                  ),
                  const SizedBox(width: LumeSpacing.sm),
                  PlaylistMenuButton(
                    id: id,
                    name: name,
                    onDeleted: () =>
                        context.canPop() ? context.pop() : context.go('/music'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One song of the playlist: a drag handle, title over artist, album,
/// length, and a remove button on hover. A tap plays the playlist from
/// it.
class _ItemRow extends StatefulWidget {
  const _ItemRow({
    required this.track,
    required this.index,
    required this.onPlay,
    required this.onRemove,
    super.key,
  });

  final Track track;
  final int index;
  final VoidCallback onPlay;
  final VoidCallback onRemove;

  @override
  State<_ItemRow> createState() => _ItemRowState();
}

class _ItemRowState extends State<_ItemRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final track = widget.track;
    return Semantics(
      label:
          '${track.title}, ${track.artist}, ${trackLength(track.durationMs)}',
      button: true,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: FocusTapTarget(
          onActivate: widget.onPlay,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.onPlay,
            child: Container(
              height: LumeSizes.trackRow,
              padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
              decoration: BoxDecoration(
                // Opaque, so a row being dragged hides the rows under it.
                color: _hover
                    ? Color.alphaBlend(
                        context.lume.controlHover,
                        context.lume.surface,
                      )
                    : context.lume.surface,
                borderRadius: BorderRadius.circular(LumeRadius.sm),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: LumeSizes.trackNumber,
                    child: Center(
                      child: ReorderableDragStartListener(
                        index: widget.index,
                        child: Tooltip(
                          message: l10n.musicPlaylistDrag,
                          child: MouseRegion(
                            cursor: SystemMouseCursors.grab,
                            child: Icon(
                              LumeIcons.gripVertical,
                              size: 16,
                              color: context.lume.textTertiary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  Expanded(
                    flex: 5,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LumeType.body.copyWith(
                            color: context.lume.textPrimary,
                          ),
                        ),
                        Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LumeType.caption.copyWith(
                            color: context.lume.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  Expanded(
                    flex: 3,
                    child: Text(
                      track.album,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LumeType.body.copyWith(
                        color: context.lume.textSecondary,
                      ),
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
                    child: _hover
                        ? IconButton(
                            tooltip: l10n.musicRemoveFromPlaylist,
                            padding: EdgeInsets.zero,
                            iconSize: 16,
                            color: context.lume.textSecondary,
                            icon: const Icon(LumeIcons.x),
                            onPressed: widget.onRemove,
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

/// Most covers in a playlist's mosaic.
const _mosaicCovers = 4;

/// The first four different album covers of [tracks], in playlist order,
/// for the playlist's mosaic (D-15).
List<String> playlistCovers(List<Track> tracks) {
  final covers = <String>{};
  for (final track in tracks) {
    final hash = track.artHash;
    if (hash != null) covers.add(hash);
    if (covers.length == _mosaicCovers) break;
  }
  return covers.toList();
}
