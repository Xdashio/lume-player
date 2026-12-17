import 'dart:async';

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
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/playlists/presentation/playlists_tab.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A track's length as the library shows it, like "3:05".
String trackLength(int durationMs) =>
    formatPlaybackTime(Duration(milliseconds: durationMs));

/// One song in a list (docs/06 — Track row): number (a play button on
/// hover), title over artist (or Title, Artist and Album columns on the
/// Songs table), album, and length. Right-click opens the
/// song menu. The song playing now shows a sound icon and its title in
/// accent (its number in accent while paused); its button pauses and plays it.
///
/// From the keyboard (docs/08 — Music) a row is a Tab stop: Enter plays
/// it and Shift+F10 or the Menu key opens the song menu.
class TrackRow extends ConsumerStatefulWidget {
  const TrackRow({
    required this.track,
    required this.number,
    this.showAlbum = true,
    this.albumUnderTitle = false,
    this.table,
    this.onPlay,
    super.key,
  });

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

  @override
  ConsumerState<TrackRow> createState() => _TrackRowState();
}

class _TrackRowState extends ConsumerState<TrackRow> {
  final _menu = MenuController();
  final _rowKey = GlobalKey();
  bool _hover = false;
  bool _menuOpen = false;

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
            shortcuts: const {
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
                  _openMenuBelow(context);
                  return null;
                },
              ),
            },
            child: MouseRegion(
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onSecondaryTapUp: (details) =>
                    _menu.open(position: details.localPosition),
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
                    color: _hover ? context.lume.controlHover : null,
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
                                  playing ? LumeIcons.pause : LumeIcons.play,
                                ),
                                onPressed: play,
                              )
                            : playing
                            ? Icon(
                                LumeIcons.audioLines,
                                size: 16,
                                color: context.lume.accent,
                              )
                            // Paused: the number in accent, not a pause icon
                            // that reads as a button.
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
                      // The song menu, for those who don't right-click. Same
                      // width as the sort button over the Songs list, so
                      // columns line up.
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
                                  onPressed: () => _openMenuBelow(button),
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
  /// submenu of the playlists by name and "New playlist…".
  List<LumeMenuEntry> _menuEntries(AppLocalizations l10n) {
    final track = widget.track;
    // Only an open menu needs the playlists.
    final playlists = _menuOpen
        ? ref.watch(playlistListProvider).value ?? const <PlaylistSummary>[]
        : const <PlaylistSummary>[];
    return [
      LumeMenuItem(
        label: l10n.musicPlayNext,
        onSelected: () => unawaited(_playNext()),
      ),
      LumeMenuItem(
        label: l10n.musicAddToQueue,
        onSelected: () => unawaited(_addToQueue()),
      ),
      LumeSubmenu(
        id: 'track-menu-playlist',
        label: l10n.musicAddToPlaylist,
        children: [
          LumeMenuItem(
            id: 'track-menu-new-playlist',
            label: '${l10n.musicNewPlaylist}…',
            onSelected: () => unawaited(_addToNewPlaylist()),
          ),
          if (playlists.isNotEmpty) const LumeMenuDivider(),
          for (final playlist in playlists)
            LumeMenuItem(
              id: 'track-menu-playlist-${playlist.id}',
              label: playlist.name,
              onSelected: () =>
                  unawaited(_addToPlaylist(playlist.id, playlist.name)),
            ),
        ],
      ),
      const LumeMenuDivider(),
      // Not on the album's own page.
      if (widget.showAlbum)
        LumeMenuItem(
          label: l10n.musicGoToAlbum,
          onSelected: () =>
              unawaited(context.push('/music/album/${track.albumId}')),
        ),
      LumeMenuItem(
        label: l10n.musicGoToArtist,
        onSelected: () =>
            unawaited(context.push('/music/artist/${track.artistId}')),
      ),
      LumeMenuItem(
        label: l10n.musicShowInFolder,
        onSelected: () => unawaited(_showInFolder()),
      ),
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

  Future<void> _playNext() async {
    final l10n = AppLocalizations.of(context);
    final track = widget.track;
    final music = ref.read(musicPlaybackProvider.notifier);
    final first = ref.read(musicPlaybackProvider).current == null;
    await music.playNext([track]);
    if (!first && mounted) {
      unawaited(showToast(context, l10n.queueAddedNext(track.title)));
    }
  }

  Future<void> _addToQueue() async {
    final l10n = AppLocalizations.of(context);
    final track = widget.track;
    final music = ref.read(musicPlaybackProvider.notifier);
    final first = ref.read(musicPlaybackProvider).current == null;
    await music.addToQueue([track]);
    if (!first && mounted) {
      unawaited(showToast(context, l10n.queueAdded(track.title)));
    }
  }

  Future<void> _addToNewPlaylist() async {
    final created = await createPlaylistFlow(context, ref);
    if (created == null || !mounted) return;
    await _addToPlaylist(created.id, created.name);
  }

  Future<void> _addToPlaylist(int id, String name) async {
    final l10n = AppLocalizations.of(context);
    final track = widget.track;
    final added = await ref.read(playlistActionsProvider.notifier).addTracks(
      id,
      [track.id],
    );
    if (!mounted) return;
    unawaited(
      showToast(
        context,
        added.isSuccess
            ? l10n.musicAddedToPlaylist(track.title, name)
            : l10n.musicPlaylistFailed,
      ),
    );
  }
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
