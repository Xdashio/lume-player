import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/application/track_selection.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/playlists/presentation/playlist_menu.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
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

  /// Whether the song finder shows under the list: from when the
  /// playlist was seen empty, so it stays while songs go in (UX-09).
  bool _finding = false;

  /// Keeps what was typed when the first song moves the finder from the
  /// empty page to under the list.
  final _finderKey = GlobalKey();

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
          MusicEmptyState(title: l10n.musicPlaylistGone),
        ],
      );
    }
    final tracks = [for (final item in items) item.track];
    final durationMs = tracks.fold(0, (sum, t) => sum + t.durationMs);
    final loaded = ref.watch(playlistTracksProvider(_id)).hasValue;
    if (loaded && items.isEmpty) _finding = true;
    final finder = _SongFinder(
      key: _finderKey,
      playlistId: _id,
      inPlaylist: {for (final t in tracks) t.id},
    );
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
        if (items.isNotEmpty) const _ColumnHeader(),
        Expanded(
          child: items.isEmpty
              ? ListView(
                  padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
                  children: [
                    MusicEmptyState(
                      title: l10n.musicPlaylistEmpty,
                      body: l10n.musicPlaylistEmptyBody,
                    ),
                    const SizedBox(height: LumeSpacing.xl),
                    finder,
                  ],
                )
              : ReorderableListView.builder(
                  key: PageStorageKey('playlist-$_id'),
                  buildDefaultDragHandles: false,
                  padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
                  footer: _finding
                      ? Padding(
                          padding: const EdgeInsets.only(top: LumeSpacing.xl),
                          child: finder,
                        )
                      : null,
                  itemCount: items.length,
                  onReorderItem: (from, to) => _move(items, from, to),
                  itemBuilder: (context, index) => _ItemRow(
                    key: ValueKey(items[index].itemId),
                    track: items[index].track,
                    index: index,
                    tracks: tracks,
                    playlistId: _id,
                    onPlay: () => _play(tracks, index),
                    onRemove: (picked) => _remove(items, picked),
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

  /// Takes [picked] out of the playlist, every copy of each, then drops
  /// the picks.
  Future<void> _remove(List<PlaylistTrack> items, List<Track> picked) async {
    final l10n = AppLocalizations.of(context);
    final ids = {for (final t in picked) t.id};
    final actions = ref.read(playlistActionsProvider.notifier);
    final id = _id;
    // Where each song was, so Undo can put it back there.
    final gone = [
      for (var i = 0; i < items.length; i++)
        if (ids.contains(items[i].track.id)) (i, items[i].track.id),
    ];
    var removed = true;
    for (final item in items) {
      if (!ids.contains(item.track.id)) continue;
      removed =
          (await actions.removeTrack(id, item.itemId)).isSuccess && removed;
    }
    ref.read(trackSelectionProvider('playlist-$id').notifier).clear();
    if (!mounted) return;
    if (!removed) {
      unawaited(showToast(context, l10n.musicPlaylistFailed));
      return;
    }
    unawaited(
      showToast(
        context,
        gone.length == 1
            ? l10n.musicRemovedFromPlaylist
            : l10n.musicRemovedManyFromPlaylist(gone.length),
        duration: LumeMotion.toastWithAction,
        actions: [
          (
            label: l10n.toastUndo,
            onPressed: () => unawaited(actions.restoreItems(id, gone)),
          ),
        ],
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
                l10n.musicPlaylistEyebrow,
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
/// length, and a remove button on hover. Like every song list (docs/07 —
/// Selecting songs) a click picks it, a double-click plays the playlist
/// from it, and the right-click menu and Delete act on every picked song.
class _ItemRow extends ConsumerStatefulWidget {
  const _ItemRow({
    required this.track,
    required this.index,
    required this.tracks,
    required this.playlistId,
    required this.onPlay,
    required this.onRemove,
    super.key,
  });

  final Track track;
  final int index;

  /// The playlist's songs in order, for picking a run with Shift.
  final List<Track> tracks;
  final int playlistId;
  final VoidCallback onPlay;

  /// Takes these songs out (every copy of each).
  final void Function(List<Track> tracks) onRemove;

  @override
  ConsumerState<_ItemRow> createState() => _ItemRowState();
}

class _ItemRowState extends ConsumerState<_ItemRow> {
  final _menu = MenuController();
  final _focus = FocusNode(debugLabel: 'PlaylistRow');
  bool _hover = false;
  Duration? _lastDown;

  String get _key => 'playlist-${widget.playlistId}';

  TrackSelection get _selection =>
      ref.read(trackSelectionProvider(_key).notifier);

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// Every picked song when this row is one of two or more, else this one.
  List<Track> _targets() {
    final picked = _selection.picked(widget.tracks);
    return picked.length > 1 && picked.any((t) => t.id == widget.track.id)
        ? picked
        : [widget.track];
  }

  void _onPointerDown(PointerDownEvent event) {
    if (event.buttons != kPrimaryButton) return;
    _focus.requestFocus();
    final keys = HardwareKeyboard.instance;
    final toggle = keys.isControlPressed || keys.isMetaPressed;
    final range = keys.isShiftPressed;
    _selection.click(widget.tracks, widget.index, range: range, toggle: toggle);
    final last = _lastDown;
    final isDouble =
        last != null && event.timeStamp - last <= kDoubleTapTimeout;
    _lastDown = isDouble ? null : event.timeStamp;
    // The drag handle and remove button have their own jobs.
    final x = event.localPosition.dx;
    final width = context.size?.width ?? double.infinity;
    final onButton =
        x < LumeSpacing.sm + LumeSizes.trackNumber ||
        x > width - LumeSpacing.sm - LumeSizes.minHit;
    if (isDouble && !onButton && !toggle && !range) widget.onPlay();
  }

  void _openMenu(Offset position) {
    _selection.pickForMenu(widget.tracks, widget.index);
    _menu.open(position: position);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final track = widget.track;
    final selected = ref.watch(
      trackSelectionProvider(_key).select((s) => s.ids.contains(track.id)),
    );
    final music = ref.read(musicPlaybackProvider.notifier);
    final base = selected
        ? context.lume.tileHover
        : _hover
        ? context.lume.controlHover
        : null;
    return LumeMenu(
      controller: _menu,
      entries: [
        LumeMenuItem(
          label: l10n.musicPlay,
          onSelected: () {
            final targets = _targets();
            if (targets.length == 1) {
              widget.onPlay();
            } else {
              unawaited(music.play(targets));
            }
          },
        ),
        LumeMenuItem(
          label: l10n.musicPlayNext,
          onSelected: () => unawaited(music.playNext(_targets())),
        ),
        LumeMenuItem(
          label: l10n.musicAddToQueue,
          onSelected: () => unawaited(music.addToQueue(_targets())),
        ),
        const LumeMenuDivider(),
        LumeMenuItem(
          label: l10n.musicRemoveFromPlaylist,
          onSelected: () => widget.onRemove(_targets()),
        ),
      ],
      child: Semantics(
        label:
            '${track.title}, ${track.artist}, ${trackLength(track.durationMs)}',
        button: true,
        selected: selected,
        onTap: widget.onPlay,
        child: FocusRing(
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.enter): widget.onPlay,
              const SingleActivator(LogicalKeyboardKey.numpadEnter):
                  widget.onPlay,
              const SingleActivator(LogicalKeyboardKey.delete): () =>
                  widget.onRemove(_targets()),
              const SingleActivator(
                LogicalKeyboardKey.keyA,
                control: true,
              ): () =>
                  _selection.selectAll(widget.tracks),
              const SingleActivator(LogicalKeyboardKey.contextMenu): () =>
                  _openMenu(
                    const Offset(LumeSizes.trackNumber, LumeSizes.trackRow),
                  ),
              const SingleActivator(LogicalKeyboardKey.f10, shift: true): () =>
                  _openMenu(
                    const Offset(LumeSizes.trackNumber, LumeSizes.trackRow),
                  ),
            },
            child: Focus(
              focusNode: _focus,
              onKeyEvent: (node, event) {
                // Esc drops the picks; with none it goes on to the page.
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.escape &&
                    ref.read(trackSelectionProvider(_key)).ids.isNotEmpty) {
                  _selection.clear();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: MouseRegion(
                onEnter: (_) => setState(() => _hover = true),
                onExit: (_) => setState(() => _hover = false),
                child: Listener(
                  onPointerDown: _onPointerDown,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onSecondaryTapUp: (details) =>
                        _openMenu(details.localPosition),
                    child: Container(
                      height: LumeSizes.trackRow,
                      padding: const EdgeInsets.symmetric(
                        horizontal: LumeSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        // Opaque, so a row being dragged hides the rows
                        // under it.
                        color: base == null
                            ? context.lume.surface
                            : Color.alphaBlend(base, context.lume.surface),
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
                                    onPressed: () =>
                                        widget.onRemove([widget.track]),
                                  )
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Titles over the playlist's songs, lined up with the rows (UX-09).
/// The playlist keeps its own order, so the titles don't sort.
class _ColumnHeader extends StatelessWidget {
  const _ColumnHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = LumeType.caption.copyWith(color: context.lume.textTertiary);
    return Container(
      key: const Key('playlist-columns'),
      height: LumeSizes.minHit,
      padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.lume.divider)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: LumeSizes.trackNumber,
            child: Text('#', textAlign: TextAlign.center, style: style),
          ),
          const SizedBox(width: LumeSpacing.md),
          Expanded(flex: 5, child: Text(l10n.musicSortTitle, style: style)),
          const SizedBox(width: LumeSpacing.md),
          Expanded(flex: 3, child: Text(l10n.musicSortAlbum, style: style)),
          SizedBox(
            width: LumeSizes.trackDuration,
            child: Align(
              alignment: Alignment.centerRight,
              child: Icon(
                LumeIcons.clock,
                size: 14,
                color: context.lume.textTertiary,
                semanticLabel: l10n.musicSortDuration,
              ),
            ),
          ),
          const SizedBox(width: LumeSizes.minHit),
        ],
      ),
    );
  }
}

/// A search box for songs to add, under an empty playlist and under the
/// list after that (UX-09): type, then Add a song straight in.
class _SongFinder extends ConsumerStatefulWidget {
  const _SongFinder({
    required this.playlistId,
    required this.inPlaylist,
    super.key,
  });

  final int playlistId;

  /// Songs already in the playlist, shown as added.
  final Set<int> inPlaylist;

  @override
  ConsumerState<_SongFinder> createState() => _SongFinderState();
}

class _SongFinderState extends ConsumerState<_SongFinder> {
  final _query = TextEditingController();
  Timer? _wait;
  String _searched = '';
  List<Track> _found = const [];

  @override
  void dispose() {
    _wait?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _changed(String text) {
    _wait?.cancel();
    _wait = Timer(LumeMotion.searchDebounce, () => unawaited(_search(text)));
  }

  Future<void> _search(String text) async {
    final query = text.trim();
    final found = query.isEmpty
        ? const <Track>[]
        : (await ref
                  .read(appDatabaseProvider)
                  .libraryDao
                  .search(
                    query,
                    songLimit: LumeSizes.finderResults,
                    groupLimit: 0,
                  ))
              .songs;
    if (!mounted || _query.text.trim() != query) return;
    setState(() {
      _searched = query;
      _found = found;
    });
  }

  Future<void> _add(Track track) async {
    final added = await ref.read(playlistActionsProvider.notifier).addTracks(
      widget.playlistId,
      [track.id],
    );
    if (!added.isSuccess && mounted) {
      unawaited(
        showToast(context, AppLocalizations.of(context).musicPlaylistFailed),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Reading width, so Add sits near the song it adds.
    return Container(
      key: const Key('playlist-finder'),
      alignment: AlignmentDirectional.topStart,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: LumeLayout.readingMaxWidth),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.musicFindSongs,
              style: LumeType.title.copyWith(color: context.lume.textPrimary),
            ),
            const SizedBox(height: LumeSpacing.sm),
            SizedBox(
              width: LumeSizes.musicSearchWidth,
              child: TextField(
                key: const Key('playlist-finder-field'),
                controller: _query,
                onChanged: _changed,
                onSubmitted: (text) => unawaited(_search(text)),
                style: LumeType.body.copyWith(color: context.lume.textPrimary),
                cursorColor: context.lume.accent,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: l10n.musicFindSongsHint,
                  hintStyle: LumeType.body.copyWith(
                    color: context.lume.textTertiary,
                  ),
                  prefixIcon: Icon(
                    LumeIcons.search,
                    size: 16,
                    color: context.lume.textTertiary,
                  ),
                  filled: true,
                  fillColor: context.lume.tile,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(LumeRadius.sm),
                    borderSide: BorderSide(color: context.lume.panelBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(LumeRadius.sm),
                    borderSide: BorderSide(color: context.lume.textSecondary),
                  ),
                ),
              ),
            ),
            const SizedBox(height: LumeSpacing.sm),
            if (_searched.isNotEmpty && _found.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: LumeSpacing.sm),
                child: Text(
                  l10n.musicFindNothing(_searched),
                  style: LumeType.body.copyWith(
                    color: context.lume.textSecondary,
                  ),
                ),
              ),
            for (final track in _found)
              _FoundRow(
                key: ValueKey('found-${track.id}'),
                track: track,
                added: widget.inPlaylist.contains(track.id),
                onAdd: () => unawaited(_add(track)),
              ),
          ],
        ),
      ),
    );
  }
}

class _FoundRow extends StatelessWidget {
  const _FoundRow({
    required this.track,
    required this.added,
    required this.onAdd,
    super.key,
  });

  final Track track;
  final bool added;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: LumeSizes.trackRow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
        child: Row(
          children: [
            SizedBox(
              width: LumeSizes.trackNumber,
              child: Center(
                child: AlbumArt(
                  artHash: track.artHash,
                  seed: albumArtSeed(track.album, track.albumArtist),
                  size: LumeSizes.finderCover,
                  radius: LumeRadius.sm / 2,
                ),
              ),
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
                      color: context.lume.textPrimary,
                    ),
                  ),
                  Text(
                    '${track.artist} · ${track.album}',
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
            if (added)
              Text(
                l10n.musicFindAdded,
                style: LumeType.caption.copyWith(
                  color: context.lume.textTertiary,
                ),
              )
            else
              OutlinedButton(
                key: ValueKey('add-${track.id}'),
                onPressed: onAdd,
                child: Text(l10n.musicFindAdd),
              ),
          ],
        ),
      ),
    );
  }
}

/// Most covers in a playlist's mosaic.
const _mosaicCovers = playlistCoverLimit;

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
