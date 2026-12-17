import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/tag_style.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/playlists/presentation/playlists_tab.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// A track's length as the library shows it, like "3:05".
String trackLength(int durationMs) =>
    formatPlaybackTime(Duration(milliseconds: durationMs));

/// The right-click menu choices on a song (docs/07 — Music).
enum TrackMenuAction {
  playNext,
  addToQueue,
  addToPlaylist,
  goToAlbum,
  goToArtist,
  showInFolder,
}

/// One song in a list (docs/06 — Track row): number (a play button on
/// hover), title over artist, album, and length. Right-click opens the
/// song menu. The song playing now shows a sound icon and its title in
/// accent; its button pauses and plays it.
///
/// From the keyboard (docs/08 — Music) a row is a Tab stop: Enter plays
/// it and Shift+F10 or the Menu key opens the song menu.
class TrackRow extends ConsumerStatefulWidget {
  const TrackRow({
    required this.track,
    required this.number,
    this.showAlbum = true,
    this.onPlay,
    super.key,
  });

  final Track track;

  /// Plays this song (with the list it is in), from the play button.
  final VoidCallback? onPlay;

  /// What the first column shows: the place in the list, or the track
  /// number on an album page.
  final int? number;

  /// Whether the album column is shown (not on an album's own page).
  final bool showAlbum;

  @override
  ConsumerState<TrackRow> createState() => _TrackRowState();
}

class _TrackRowState extends ConsumerState<TrackRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final track = widget.track;
    final secondary = LumeType.body.copyWith(color: context.lume.textSecondary);
    final music = ref.watch(musicPlaybackProvider);
    final isCurrent = music.current?.path == track.path;
    final playing = isCurrent && music.loaded && music.playing;
    final play = isCurrent ? _toggle : widget.onPlay;
    return Semantics(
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
            SingleActivator(LogicalKeyboardKey.contextMenu): _TrackMenuIntent(),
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
                final box = context.findRenderObject()! as RenderBox;
                unawaited(
                  _showMenu(
                    box.localToGlobal(box.size.bottomLeft(Offset.zero)),
                  ),
                );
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
                  unawaited(_showMenu(details.globalPosition)),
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
                                playing ? LucideIcons.pause : LucideIcons.play,
                              ),
                              onPressed: play,
                            )
                          : isCurrent
                          ? Icon(
                              playing
                                  ? LucideIcons.audioLines
                                  : LucideIcons.pause,
                              size: 16,
                              color: context.lume.accent,
                            )
                          : Text(
                              widget.number?.toString() ?? '',
                              textAlign: TextAlign.center,
                              style: LumeType.mono.copyWith(
                                color: context.lume.textTertiary,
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
                              color: isCurrent
                                  ? context.lume.accent
                                  : context.lume.textPrimary,
                            ),
                          ),
                          Text(
                            track.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LumeType.caption.copyWith(
                              color: tagColor(
                                track.artist,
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
                                icon: const Icon(LucideIcons.ellipsis),
                                onPressed: () {
                                  final box =
                                      button.findRenderObject()! as RenderBox;
                                  unawaited(
                                    _showMenu(
                                      box.localToGlobal(
                                        box.size.bottomLeft(Offset.zero),
                                      ),
                                    ),
                                  );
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
    );
  }

  void _toggle() =>
      unawaited(ref.read(musicPlaybackProvider.notifier).toggle());

  Future<void> _showMenu(Offset position) async {
    final l10n = AppLocalizations.of(context);
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    PopupMenuItem<TrackMenuAction> item(TrackMenuAction value, String label) =>
        PopupMenuItem(
          value: value,
          child: Text(
            label,
            style: LumeType.body.copyWith(color: context.lume.textPrimary),
          ),
        );
    final where = RelativeRect.fromRect(
      position & Size.zero,
      Offset.zero & overlay.size,
    );
    final choice = await showMenu<TrackMenuAction>(
      context: context,
      color: context.lume.panel,
      position: where,
      items: [
        item(TrackMenuAction.playNext, l10n.musicPlayNext),
        item(TrackMenuAction.addToQueue, l10n.musicAddToQueue),
        item(TrackMenuAction.addToPlaylist, '${l10n.musicAddToPlaylist} ›'),
        const PopupMenuDivider(),
        // Not on the album's own page.
        if (widget.showAlbum)
          item(TrackMenuAction.goToAlbum, l10n.musicGoToAlbum),
        item(TrackMenuAction.goToArtist, l10n.musicGoToArtist),
        item(TrackMenuAction.showInFolder, l10n.musicShowInFolder),
      ],
    );
    if (choice == null || !mounted) return;
    final track = widget.track;
    switch (choice) {
      case TrackMenuAction.goToAlbum:
        unawaited(context.push('/music/album/${track.albumId}'));
      case TrackMenuAction.goToArtist:
        unawaited(context.push('/music/artist/${track.artistId}'));
      case TrackMenuAction.showInFolder:
        final shown = await ref
            .read(libraryActionsProvider.notifier)
            .showInFolder(track.path);
        if (!shown && mounted) {
          unawaited(showToast(context, l10n.recentRevealFailed));
        }
      case TrackMenuAction.playNext:
        final music = ref.read(musicPlaybackProvider.notifier);
        final first = ref.read(musicPlaybackProvider).current == null;
        await music.playNext([track]);
        if (!first && mounted) {
          unawaited(showToast(context, l10n.queueAddedNext(track.title)));
        }
      case TrackMenuAction.addToQueue:
        final music = ref.read(musicPlaybackProvider.notifier);
        final first = ref.read(musicPlaybackProvider).current == null;
        await music.addToQueue([track]);
        if (!first && mounted) {
          unawaited(showToast(context, l10n.queueAdded(track.title)));
        }
      case TrackMenuAction.addToPlaylist:
        await _addToPlaylist(where);
    }
  }

  /// The "Add to playlist ›" step: a second menu, where the first was,
  /// listing the playlists by name and "New playlist…" (docs/07). A
  /// popup menu has no submenus, so it opens after the first closes.
  Future<void> _addToPlaylist(RelativeRect where) async {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(playlistActionsProvider.notifier);
    final List<Playlist> playlists;
    try {
      playlists = await actions.forMenu();
    } on Object {
      if (mounted) unawaited(showToast(context, l10n.musicPlaylistFailed));
      return;
    }
    if (!mounted) return;
    const newPlaylist = -1;
    final picked = await showMenu<int>(
      context: context,
      color: context.lume.panel,
      position: where,
      items: [
        PopupMenuItem(
          value: newPlaylist,
          child: Text(
            '${l10n.musicNewPlaylist}…',
            style: LumeType.body.copyWith(color: context.lume.textPrimary),
          ),
        ),
        if (playlists.isNotEmpty) const PopupMenuDivider(),
        for (final playlist in playlists)
          PopupMenuItem(
            value: playlist.id,
            child: Text(
              playlist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: LumeType.body.copyWith(color: context.lume.textPrimary),
            ),
          ),
      ],
    );
    if (picked == null || !mounted) return;
    final int id;
    final String name;
    if (picked == newPlaylist) {
      final created = await createPlaylistFlow(context, ref);
      if (created == null) return;
      id = created.id;
      name = created.name;
    } else {
      id = picked;
      name = playlists.firstWhere((p) => p.id == picked).name;
    }
    if (!mounted) return;
    final track = widget.track;
    final added = await actions.addTracks(id, [track.id]);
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
