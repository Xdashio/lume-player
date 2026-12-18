import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/tag_style.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/application/songs_table.dart';
import 'package:lume/features/music_library/application/track_selection.dart';
import 'package:lume/features/music_library/presentation/song_actions.dart';
import 'package:lume/features/open_files/application/loose_tracks.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A track's length as the library shows it, like "3:05".
String trackLength(int durationMs) =>
    formatPlaybackTime(Duration(milliseconds: durationMs));

/// Where a row sits, so it can be picked with the others (docs/07 —
/// Selecting songs): the list's key for [trackSelectionProvider], the
/// whole list in order, and the row's place in it.
typedef TrackListPosition = ({String key, List<Track> tracks, int index});

/// One song in a list (docs/06 — Track row): number (a play button on
/// hover), title over artist (or Title, Artist and Album columns on the
/// Songs table), album, and length. Right-click opens the
/// song menu. The song playing now shows a sound icon and its title in
/// accent (its number in accent while paused); its button pauses and plays it.
///
/// A double-click plays it. With [inList], a click picks the row (Ctrl
/// adds or removes one, Shift picks a run) and the song menu acts on every
/// picked song.
///
/// From the keyboard (docs/08 — Music) a row is a Tab stop: Enter plays
/// it, Shift+F10 or the Menu key opens the song menu, Ctrl+A picks the
/// whole list and Esc drops the picks.
class TrackRow extends ConsumerStatefulWidget {
  const TrackRow({
    required this.track,
    required this.number,
    this.showAlbum = true,
    this.albumUnderTitle = false,
    this.sameArtist,
    this.table,
    this.onPlay,
    this.inList,
    super.key,
  });

  /// Lets the row be picked with others in its list. Null: no picking.
  final TrackListPosition? inList;

  /// On the Songs table (D-09): one line with Title, Artist and Album
  /// columns at these widths and this density. Null keeps title over
  /// artist, as album and playlist pages show it.
  final SongsTableLayout? table;

  final Track track;

  /// Plays this song (with the list it is in), from the play button.
  final VoidCallback? onPlay;

  /// What the first column shows: the place in the list, or the track
  /// number on an album page.
  final int? number;

  /// Whether the album column is shown (not on an album's own page).
  final bool showAlbum;

  /// Puts the album under the title in place of the artist, for an
  /// artist's own page, where the artist is the same on every row (D-10).
  final bool albumUnderTitle;

  /// The artist the whole list shares, like an album's artist: rows by
  /// that artist leave it out rather than repeat it on every line (UX-08).
  final String? sameArtist;

  @override
  ConsumerState<TrackRow> createState() => _TrackRowState();
}

class _TrackRowState extends ConsumerState<TrackRow> {
  final _menu = MenuController();
  final _rowKey = GlobalKey();
  final _focus = FocusNode(debugLabel: 'TrackRow');
  bool _hover = false;
  bool _menuOpen = false;

  /// When and where the last primary click landed, to spot a double-click.
  Duration? _lastDown;

  /// Filled when a drag starts (UX-09b).
  final _drag = SongDrag();

  /// A plain press on a row that is one of several picked songs keeps
  /// them all until the button comes up without a drag, so the press can
  /// start a drag of every picked song.
  bool _narrowOnUp = false;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  TrackSelection? get _selection => switch (widget.inList) {
    final at? => ref.read(trackSelectionProvider(at.key).notifier),
    null => null,
  };

  /// The songs the menu acts on: every picked song when this row is one
  /// of two or more, else just this one.
  List<Track> _targets() {
    final at = widget.inList;
    if (at == null) return [widget.track];
    final picked = ref
        .read(trackSelectionProvider(at.key).notifier)
        .picked(at.tracks);
    return picked.length > 1 && picked.any((t) => t.id == widget.track.id)
        ? picked
        : [widget.track];
  }

  void _onPointerDown(PointerDownEvent event) {
    if (event.buttons != kPrimaryButton) return;
    _focus.requestFocus();
    // The number and "…" columns have their own buttons.
    final x = event.localPosition.dx;
    final width = _rowKey.currentContext?.size?.width ?? double.infinity;
    final onButton =
        x < LumeSpacing.sm + LumeSizes.trackNumber ||
        x > width - LumeSpacing.sm - LumeSizes.minHit;
    final keys = HardwareKeyboard.instance;
    final toggle = keys.isControlPressed || keys.isMetaPressed;
    final range = keys.isShiftPressed;
    if (widget.inList case final at?) {
      final picked = ref.read(trackSelectionProvider(at.key)).ids;
      _narrowOnUp =
          !range &&
          !toggle &&
          picked.length > 1 &&
          picked.contains(widget.track.id);
      if (!_narrowOnUp) {
        _selection?.click(at.tracks, at.index, range: range, toggle: toggle);
      }
    }
    final last = _lastDown;
    final isDouble =
        last != null && event.timeStamp - last <= kDoubleTapTimeout;
    _lastDown = isDouble ? null : event.timeStamp;
    if (isDouble && !onButton && !toggle && !range) widget.onPlay?.call();
  }

  void _onPointerUp(PointerUpEvent event) {
    if (!_narrowOnUp) return;
    _narrowOnUp = false;
    if (widget.inList case final at?) _selection?.click(at.tracks, at.index);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final track = widget.track;
    final secondary = LumeType.body.copyWith(color: context.lume.textSecondary);
    final music = ref.watch(musicPlaybackProvider);
    final isCurrent = music.current?.path == track.path;
    final playing = isCurrent && music.loaded && music.playing;
    final play = isCurrent ? _toggle : widget.onPlay;
    final under = widget.albumUnderTitle ? track.album : track.artist;
    final showUnder =
        widget.albumUnderTitle || track.artist != widget.sameArtist;
    final selected = switch (widget.inList) {
      final at? => ref.watch(
        trackSelectionProvider(at.key).select((s) => s.ids.contains(track.id)),
      ),
      null => false,
    };
    // The menu sits outside the row's focus ring, so its own focus
    // doesn't light the ring while it is open.
    return LumeMenu(
      controller: _menu,
      entries: _menuEntries(l10n),
      onOpen: () => setState(() => _menuOpen = true),
      onClose: () => setState(() => _menuOpen = false),
      child: Semantics(
        label:
            '${track.title}, ${track.artist}, ${trackLength(track.durationMs)}',
        button: true,
        onTap: play,
        excludeSemantics: true,
        child: FocusRing(
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          child: FocusableActionDetector(
            focusNode: _focus,
            shortcuts: const {
              SingleActivator(LogicalKeyboardKey.keyA, control: true):
                  _SelectAllIntent(),
              SingleActivator(LogicalKeyboardKey.keyA, meta: true):
                  _SelectAllIntent(),
              SingleActivator(LogicalKeyboardKey.escape): _ClearIntent(),
              SingleActivator(LogicalKeyboardKey.enter): _EnterIntent(),
              SingleActivator(LogicalKeyboardKey.numpadEnter): _EnterIntent(),
              SingleActivator(LogicalKeyboardKey.f10, shift: true):
                  _TrackMenuIntent(),
              SingleActivator(LogicalKeyboardKey.contextMenu):
                  _TrackMenuIntent(),
            },
            actions: {
              _EnterIntent: CallbackAction<_EnterIntent>(
                onInvoke: (_) {
                  play?.call();
                  return null;
                },
              ),
              _TrackMenuIntent: CallbackAction<_TrackMenuIntent>(
                onInvoke: (_) {
                  if (widget.inList case final at?) {
                    _selection?.pickForMenu(at.tracks, at.index);
                  }
                  _openMenuBelow(context);
                  return null;
                },
              ),
              _SelectAllIntent: _WhenAction<_SelectAllIntent>(
                enabled: () => widget.inList != null,
                onInvoke: () {
                  if (widget.inList case final at?) {
                    _selection?.selectAll(at.tracks);
                  }
                },
              ),
              // Esc only drops picks; with none it goes on to the page.
              _ClearIntent: _WhenAction<_ClearIntent>(
                enabled: () => switch (widget.inList) {
                  final at? =>
                    ref.read(trackSelectionProvider(at.key)).ids.isNotEmpty,
                  null => false,
                },
                onInvoke: () => _selection?.clear(),
              ),
            },
            child: MouseRegion(
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              child: Listener(
                onPointerDown: _onPointerDown,
                onPointerUp: _onPointerUp,
                child: Draggable<SongDrag>(
                  data: _drag,
                  dragAnchorStrategy: pointerDragAnchorStrategy,
                  // The page's own overlay stops at the sidebar's edge.
                  rootOverlay: true,
                  onDragStarted: () {
                    _narrowOnUp = false;
                    _drag.tracks = _targets();
                  },
                  feedback: Transform.translate(
                    offset: const Offset(LumeSpacing.md, LumeSpacing.md),
                    child: SongDragChip(drag: _drag),
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onSecondaryTapUp: (details) {
                      if (widget.inList case final at?) {
                        _selection?.pickForMenu(at.tracks, at.index);
                      }
                      _menu.open(position: details.localPosition);
                    },
                    child: Container(
                      key: _rowKey,
                      height: switch (widget.table) {
                        (compact: true, artist: _, album: _) =>
                          LumeSongsTable.rowCompact,
                        _ => LumeSizes.trackRow,
                      },
                      padding: const EdgeInsets.symmetric(
                        horizontal: LumeSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? context.lume.tileHover
                            : _hover
                            ? context.lume.controlHover
                            : null,
                        borderRadius: BorderRadius.circular(LumeRadius.sm),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: LumeSizes.trackNumber,
                            child: _hover
                                ? IconButton(
                                    tooltip: playing
                                        ? l10n.musicPause
                                        : l10n.musicPlay,
                                    padding: EdgeInsets.zero,
                                    iconSize: 16,
                                    color: isCurrent
                                        ? context.lume.accent
                                        : context.lume.textSecondary,
                                    icon: Icon(
                                      playing
                                          ? LumeIcons.pause
                                          : LumeIcons.play,
                                    ),
                                    onPressed: play,
                                  )
                                : playing
                                ? Icon(
                                    LumeIcons.audioLines,
                                    size: 16,
                                    color: context.lume.accent,
                                  )
                                // Paused: the number in accent, not a pause
                                // icon that reads as a button.
                                : Text(
                                    widget.number?.toString() ?? '',
                                    textAlign: TextAlign.center,
                                    style: LumeType.mono.copyWith(
                                      color: isCurrent
                                          ? context.lume.accent
                                          : context.lume.textTertiary,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: LumeSpacing.md),
                          if (widget.table case final table?) ...[
                            Expanded(
                              child: Text(
                                track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LumeType.body.copyWith(
                                  color: isCurrent
                                      ? context.lume.accent
                                      : context.lume.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: LumeSpacing.md),
                            SizedBox(
                              width: table.artist,
                              child: Text(
                                track.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: secondary.copyWith(
                                  color: tagColor(
                                    track.artist,
                                    context.lume.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: LumeSpacing.md),
                            SizedBox(
                              width: table.album,
                              child: Text(
                                track.album,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: secondary.copyWith(
                                  color: tagColor(
                                    track.album,
                                    context.lume.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ] else ...[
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
                                      color: isCurrent
                                          ? context.lume.accent
                                          : context.lume.textPrimary,
                                    ),
                                  ),
                                  if (showUnder)
                                    Text(
                                      under,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LumeType.caption.copyWith(
                                        color: tagColor(
                                          under,
                                          context.lume.textSecondary,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (widget.showAlbum) ...[
                              const SizedBox(width: LumeSpacing.md),
                              Expanded(
                                flex: 3,
                                child: Text(
                                  track.album,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: secondary.copyWith(
                                    color: tagColor(
                                      track.album,
                                      context.lume.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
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
                          // The song menu, for those who don't right-click.
                          // Same width as the sort button over the Songs
                          // list, so columns line up.
                          SizedBox(
                            width: LumeSizes.minHit,
                            child: _hover
                                ? Builder(
                                    builder: (button) => IconButton(
                                      tooltip: l10n.musicMore,
                                      padding: EdgeInsets.zero,
                                      iconSize: 16,
                                      color: context.lume.textSecondary,
                                      icon: const Icon(LumeIcons.ellipsis),
                                      onPressed: () {
                                        if (widget.inList case final at?) {
                                          _selection?.pickForMenu(
                                            at.tracks,
                                            at.index,
                                          );
                                        }
                                        _openMenuBelow(button);
                                      },
                                    ),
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

  void _toggle() =>
      unawaited(ref.read(musicPlaybackProvider.notifier).toggle());

  /// Opens the song menu under [anchor]: the row, or its "…" button.
  void _openMenuBelow(BuildContext anchor) {
    final row = _rowKey.currentContext?.findRenderObject() as RenderBox?;
    final box = anchor.findRenderObject() as RenderBox?;
    if (row == null || box == null) return;
    _menu.open(
      position: row.globalToLocal(
        box.localToGlobal(box.size.bottomLeft(Offset.zero)),
      ),
    );
  }

  /// The song menu (docs/07 — Music), with "Add to playlist" as a
  /// submenu of the playlists by name and "New playlist…". With two or
  /// more songs picked it acts on all of them and leaves out what fits
  /// one song only.
  List<LumeMenuEntry> _menuEntries(AppLocalizations l10n) {
    final track = widget.track;
    // Only an open menu needs the playlists and the picks.
    final playlists = _menuOpen
        ? ref.watch(playlistListProvider).value ?? const <PlaylistSummary>[]
        : const <PlaylistSummary>[];
    final targets = _menuOpen ? _targets() : [track];
    final many = targets.length > 1;
    return [
      LumeMenuItem(
        label: many ? l10n.musicPlayPicked(targets.length) : l10n.musicPlay,
        onSelected: many
            ? () => unawaited(_playPicked(targets))
            : widget.onPlay,
      ),
      LumeMenuItem(
        label: l10n.musicPlayNext,
        onSelected: () => unawaited(_playNext(targets)),
      ),
      LumeMenuItem(
        label: l10n.musicAddToQueue,
        onSelected: () => unawaited(_addToQueue(targets)),
      ),
      // Songs opened from outside the library (docs/07) can't go in a
      // playlist and have no album or artist page.
      if (!targets.any((t) => t.isLoose))
        LumeSubmenu(
          id: 'track-menu-playlist',
          label: l10n.musicAddToPlaylist,
          children: [
            LumeMenuItem(
              id: 'track-menu-new-playlist',
              label: '${l10n.musicNewPlaylist}…',
              onSelected: () => unawaited(_addToNewPlaylist(targets)),
            ),
            if (playlists.isNotEmpty) const LumeMenuDivider(),
            for (final playlist in playlists)
              LumeMenuItem(
                id: 'track-menu-playlist-${playlist.id}',
                label: playlist.name,
                onSelected: () => unawaited(
                  _addToPlaylist(targets, playlist.id, playlist.name),
                ),
              ),
          ],
        ),
      if (!many) ...[
        const LumeMenuDivider(),
        // Not on the album's own page.
        if (widget.showAlbum && !track.isLoose)
          LumeMenuItem(
            label: l10n.musicGoToAlbum,
            onSelected: () =>
                unawaited(context.push('/music/album/${track.albumId}')),
          ),
        if (!track.isLoose)
          LumeMenuItem(
            label: l10n.musicGoToArtist,
            onSelected: () =>
                unawaited(context.push('/music/artist/${track.artistId}')),
          ),
        LumeMenuItem(
          label: l10n.musicShowInFolder,
          onSelected: () => unawaited(_showInFolder()),
        ),
      ],
    ];
  }

  Future<void> _showInFolder() async {
    final l10n = AppLocalizations.of(context);
    final shown = await ref
        .read(libraryActionsProvider.notifier)
        .showInFolder(widget.track.path);
    if (!shown && mounted) {
      unawaited(showToast(context, l10n.recentRevealFailed));
    }
  }

  Future<void> _playPicked(List<Track> tracks) async {
    await ref.read(musicPlaybackProvider.notifier).play(tracks);
    _selection?.clear();
  }

  Future<void> _playNext(List<Track> tracks) =>
      playSongsNext(context, ref, tracks);

  Future<void> _addToQueue(List<Track> tracks) =>
      queueSongs(context, ref, tracks);

  Future<void> _addToNewPlaylist(List<Track> tracks) =>
      addSongsToNewPlaylist(context, ref, tracks);

  Future<void> _addToPlaylist(List<Track> tracks, int id, String name) =>
      addSongsToPlaylist(context, ref, tracks, id, name);
}

/// An action that only runs (and only takes the key) while [enabled].
class _WhenAction<T extends Intent> extends Action<T> {
  _WhenAction({required this.enabled, required this.onInvoke});

  final bool Function() enabled;
  final VoidCallback onInvoke;

  @override
  bool isEnabled(T intent) => enabled();

  @override
  Object? invoke(T intent) {
    onInvoke();
    return null;
  }
}

/// Ctrl+A on a row: picks the whole list.
class _SelectAllIntent extends Intent {
  const _SelectAllIntent();
}

/// Esc on a row: drops the picks.
class _ClearIntent extends Intent {
  const _ClearIntent();
}

/// Opens the song menu from the keyboard.
class _TrackMenuIntent extends Intent {
  const _TrackMenuIntent();
}

/// Enter on a focused row. Its own intent, not [ActivateIntent], so Space
/// (which the app maps to activate) keeps its play/pause meaning.
class _EnterIntent extends Intent {
  const _EnterIntent();
}
