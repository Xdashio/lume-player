import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/art_colour.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/lume_slider.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/data/db/database.dart' show Track;
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/mini_bar.dart'
    show musicProgress;
import 'package:lume/features/music_library/presentation/song_actions.dart';
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:lume/features/now_playing/presentation/cover_flight.dart';
import 'package:lume/features/now_playing/presentation/now_playing_panel.dart';
import 'package:lume/features/open_files/application/loose_tracks.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/features/video_player/presentation/widgets/seek_bar.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

/// Whether Now Playing shows: open, with a song queued.
final _shownProvider = Provider<bool>(
  (ref) =>
      ref.watch(nowPlayingProvider) &&
      ref.watch(musicPlaybackProvider.select((m) => m.current != null)),
);

/// Shows [NowPlayingView] over the whole shell while it is open and a song
/// is queued. It fades in over [LumeMotion.slow] while the cover moves up
/// from the mini bar to its place, and back down on close (D-16). With
/// reduced motion it only fades, at once.
class NowPlayingOverlay extends ConsumerStatefulWidget {
  const NowPlayingOverlay({super.key});

  @override
  ConsumerState<NowPlayingOverlay> createState() => _NowPlayingOverlayState();
}

class _NowPlayingOverlayState extends ConsumerState<NowPlayingOverlay>
    with SingleTickerProviderStateMixin {
  late final _flight = AnimationController(vsync: this)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed) _land();
    });
  Track? _track;
  Rect? _from;
  Rect? _to;
  bool _opening = true;

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  /// Moves the cover between the mini bar and Now Playing, once the frame
  /// that opens or closes the view is laid out.
  void _fly({required bool opening}) {
    if (MediaQuery.disableAnimationsOf(context)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final track = ref.read(musicPlaybackProvider).current;
      final spots = ref.read(coverSpotsProvider);
      final self = context.findRenderObject();
      final mini = spots.rectOf(CoverSpotKind.miniBar, self);
      final big = spots.rectOf(CoverSpotKind.nowPlaying, self);
      if (track == null || mini == null || big == null) return;
      setState(() {
        _track = track;
        _opening = opening;
        _from = opening ? mini : big;
        _to = opening ? big : mini;
      });
      ref.read(coverFlightProvider.notifier).set(flying: true);
      _flight
        ..duration = LumeMotion.durationOf(context, LumeMotion.slow)
        ..forward(from: 0);
    });
  }

  void _land() {
    if (!mounted) return;
    ref.read(coverFlightProvider.notifier).set(flying: false);
    setState(() => _from = _to = _track = null);
  }

  @override
  Widget build(BuildContext context) {
    // A video takes the one player, so Now Playing steps aside for it.
    ref
      ..listen(playerControllerProvider.select((s) => s.mode), (_, mode) {
        if (mode == PlaybackMode.video) {
          ref.read(nowPlayingProvider.notifier).close();
        }
      })
      ..listen(_shownProvider, (was, shown) {
        if (was != shown) _fly(opening: shown);
      });
    final open = ref.watch(_shownProvider);
    final track = _track;
    final from = _from;
    final to = _to;
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: LumeMotion.durationOf(context, LumeMotion.slow),
            switchInCurve: LumeMotion.baseCurve,
            switchOutCurve: LumeMotion.baseCurve.flipped,
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            layoutBuilder: (current, previous) =>
                Stack(children: [...previous, ?current]),
            child: open
                ? const NowPlayingView(key: ValueKey('now-playing'))
                : const SizedBox.shrink(),
          ),
        ),
        if (track != null && from != null && to != null)
          CoverFlight(
            track: track,
            from: from,
            to: to,
            fromRadius: _opening ? LumeRadius.sm : LumeRadius.lg,
            toRadius: _opening ? LumeRadius.lg : LumeRadius.sm,
            progress: _flight,
          ),
      ],
    );
  }
}

/// Now Playing (docs/07, D-16): the cover's colours fill the background;
/// the song sits on the left third with its cover, title, seek, controls
/// and volume all on one left edge; Lyrics or Queue take the rest as the
/// main stage, with no card. In a narrow window the stage sits under the
/// song. Esc or the close button goes back to where the user was.
class NowPlayingView extends ConsumerStatefulWidget {
  const NowPlayingView({super.key});

  /// From this width the stage sits beside the song, not under it.
  static const splitWidth = 880.0;

  @override
  ConsumerState<NowPlayingView> createState() => _NowPlayingViewState();
}

class _NowPlayingViewState extends ConsumerState<NowPlayingView> {
  final _focus = FocusNode(debugLabel: 'NowPlaying');

  @override
  void initState() {
    super.initState();
    // Something behind (the music page, the music keys) usually holds
    // focus, so autofocus wouldn't take it; Esc needs it here.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final music = ref.watch(musicPlaybackProvider);
    final track = music.current;
    if (track == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final close = ref.read(nowPlayingProvider.notifier).close;
    final topBar = SizedBox(
      height: LumeNowPlaying.topBar,
      child: _TopBar(onClose: close),
    );

    return Focus(
      focusNode: _focus,
      onKeyEvent: (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.escape) {
          close();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Semantics(
        container: true,
        scopesRoute: true,
        explicitChildNodes: true,
        label: l10n.nowPlayingTitle,
        child: Material(
          color: context.lume.surface,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ArtWash(artHash: track.artHash),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, box) {
                    if (box.maxWidth >= NowPlayingView.splitWidth) {
                      final songWidth =
                          (box.maxWidth * LumeNowPlaying.songShare).clamp(
                            LumeNowPlaying.songMin,
                            LumeNowPlaying.songMax,
                          );
                      final artSize =
                          (box.maxHeight -
                                  LumeNowPlaying.topBar -
                                  LumeNowPlaying.underArt -
                                  LumeSpacing.xxl)
                              .clamp(LumeNowPlaying.artMin, songWidth);
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(
                              left: LumeSpacing.xxxl,
                              right: LumeSpacing.xxxl * 2,
                            ),
                            child: SizedBox(
                              width: songWidth,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  topBar,
                                  // Centred in the height left, so a tall
                                  // window has no empty space under it
                                  // (UX-07); scrolls when it doesn't fit.
                                  Expanded(
                                    child: LayoutBuilder(
                                      builder: (context, column) =>
                                          SingleChildScrollView(
                                            padding: const EdgeInsets.only(
                                              top: LumeSpacing.lg,
                                              bottom: LumeSpacing.xxl,
                                            ),
                                            child: ConstrainedBox(
                                              constraints: BoxConstraints(
                                                minHeight: math.max(
                                                  0,
                                                  column.maxHeight -
                                                      LumeSpacing.lg -
                                                      LumeSpacing.xxl,
                                                ),
                                              ),
                                              child: Align(
                                                alignment: Alignment.centerLeft,
                                                child: _Song(
                                                  track: track,
                                                  music: music,
                                                  artSize: artSize,
                                                ),
                                              ),
                                            ),
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(
                                right: LumeSpacing.xxl,
                              ),
                              child: NowPlayingPanel(
                                track: track,
                                music: music,
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    // Narrow windows: the song, then the stage under it.
                    final inner = box.maxWidth - LumeSpacing.xxl * 2;
                    final beside = box.maxWidth >= LumeNowPlaying.sideBySide;
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LumeSpacing.xxl,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          topBar,
                          Align(
                            alignment: Alignment.topLeft,
                            child: _Song(
                              track: track,
                              music: music,
                              artSize: beside
                                  ? LumeNowPlaying.narrowArt
                                  : math.min(inner, 320),
                              besideWidth: beside ? inner : null,
                            ),
                          ),
                          const SizedBox(height: LumeSpacing.xl),
                          SizedBox(
                            height: (box.maxHeight - LumeNowPlaying.topBar)
                                .clamp(360.0, 720.0),
                            // Tab names and lyrics on the cover's edge.
                            child: Transform.translate(
                              offset: const Offset(-LumeSpacing.md, 0),
                              child: NowPlayingPanel(
                                track: track,
                                music: music,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Close and the view's name, at the top left.
class _TopBar extends StatelessWidget {
  const _TopBar({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Transform.translate(
          // The chevron's own edge, not its button's, lines up with the
          // cover under it.
          offset: const Offset(-LumeSpacing.md, 0),
          child: IconButton(
            tooltip: l10n.nowPlayingClose,
            color: context.lume.textPrimary,
            icon: const Icon(LumeIcons.chevronDown, size: 22),
            onPressed: onClose,
          ),
        ),
        Text(
          l10n.nowPlayingHeading,
          style: LumeType.body.copyWith(color: context.lume.textSecondary),
        ),
      ],
    );
  }
}

/// The song: cover, title, artist and album, seek, controls and volume,
/// all on the cover's left edge and no wider than it. With [besideWidth]
/// the cover sits on the left and the rest beside it, in that width.
class _Song extends ConsumerWidget {
  const _Song({
    required this.track,
    required this.music,
    required this.artSize,
    this.besideWidth,
  });

  final Track track;
  final MusicPlayback music;
  final double artSize;
  final double? besideWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cover = CoverSpot(
      kind: CoverSpotKind.nowPlaying,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(LumeRadius.lg),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66000000),
              blurRadius: 32,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: AlbumArt(
          artHash: track.artHash,
          seed: albumArtSeed(track.album, track.albumArtist),
          size: artSize,
          radius: LumeRadius.lg,
        ),
      ),
    );
    final details = [
      Row(
        children: [
          Expanded(
            child: _Line(
              track.title,
              LumeType.displayS.copyWith(color: context.lume.textPrimary),
            ),
          ),
          const SizedBox(width: LumeSpacing.sm),
          _SongMenu(track: track),
        ],
      ),
      const SizedBox(height: LumeSpacing.xs),
      _Line(
        [
          track.artist,
          track.album,
        ].where((s) => s.trim().isNotEmpty).join('  ·  '),
        LumeType.body.copyWith(color: context.lume.textSecondary),
      ),
      const SizedBox(height: LumeSpacing.lg),
      _Transport(music: music),
    ];
    final width = besideWidth;
    if (width != null) {
      return SizedBox(
        width: width,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            cover,
            const SizedBox(width: LumeSpacing.xxl),
            Expanded(
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: LumeNowPlaying.songMax,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: details,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return SizedBox(
      width: artSize,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          cover,
          const SizedBox(height: LumeSpacing.xl),
          ...details,
        ],
      ),
    );
  }
}

/// Seek, the controls spread edge to edge, and volume across the full
/// width under them.
class _Transport extends ConsumerWidget {
  const _Transport({required this.music});

  final MusicPlayback music;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final player = ref.watch(playerControllerProvider);
    final controller = ref.read(musicPlaybackProvider.notifier);
    final playerController = ref.read(playerControllerProvider.notifier);
    final progress = musicProgress(music, player);
    final playing = music.loaded && music.playing;
    final time = LumeType.mono.copyWith(color: context.lume.textSecondary);

    void setVolume(double volume) {
      // Moving the slider up from muted unmutes, like an OS mixer.
      if (player.muted && volume > 0) {
        unawaited(playerController.toggleMute());
      }
      unawaited(playerController.setVolume(volume));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SeekBar(
          position: progress.position,
          duration: progress.duration,
          buffered: music.loaded ? player.buffered : 0,
          onSeek: (at) => unawaited(controller.seek(at)),
        ),
        const SizedBox(height: LumeSpacing.xs),
        Row(
          children: [
            Text(formatPlaybackTime(progress.position), style: time),
            const Spacer(),
            Text(formatPlaybackTime(progress.duration), style: time),
          ],
        ),
        const SizedBox(height: LumeSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _ModeButton(
              tooltip: music.shuffle
                  ? l10n.queueShuffleOn
                  : l10n.queueShuffleOff,
              icon: LumeIcons.shuffle,
              on: music.shuffle,
              onPressed: () => unawaited(controller.toggleShuffle()),
            ),
            _ControlButton(
              icon: LumeIcons.skipBack,
              tooltip: l10n.miniBarPrevious(_mod(context)),
              onPressed: () => unawaited(controller.previous()),
            ),
            _PlayButton(
              playing: playing,
              tooltip: playing ? l10n.miniBarPause : l10n.miniBarPlay,
              onPressed: () => unawaited(controller.toggle()),
            ),
            _ControlButton(
              icon: LumeIcons.skipForward,
              tooltip: l10n.miniBarNext(_mod(context)),
              onPressed: music.hasNext
                  ? () => unawaited(controller.next())
                  : null,
            ),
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
          ],
        ),
        const SizedBox(height: LumeSpacing.md),
        Row(
          children: [
            Transform.translate(
              offset: const Offset(-LumeSpacing.sm, 0),
              child: IconButton(
                tooltip: player.muted
                    ? l10n.nowPlayingUnmute
                    : l10n.nowPlayingMute,
                color: context.lume.textSecondary,
                icon: Icon(
                  player.muted || player.volume <= 0
                      ? LumeIcons.volumeX
                      : player.volume < 50
                      ? LumeIcons.volume1
                      : LumeIcons.volume2,
                  size: 18,
                ),
                onPressed: () => unawaited(playerController.toggleMute()),
              ),
            ),
            Expanded(
              child: LumeSlider(
                value: player.muted ? 0 : (player.volume / 100).clamp(0.0, 1.0),
                onChanged: (v) => setVolume(v * 100),
                semanticLabel: l10n.playerVolume,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String _mod(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.macOS ? '⌘' : 'Ctrl';

/// "…" beside the song's name (UX-07): add it to a playlist, go to its
/// album or artist (closing Now Playing), or show its file. A song opened
/// from outside the library only shows its file.
class _SongMenu extends ConsumerWidget {
  const _SongMenu({required this.track});

  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists =
        ref.watch(playlistListProvider).value ?? const <PlaylistSummary>[];
    final songs = [track];
    void goTo(String path) {
      final router = GoRouter.of(context);
      ref.read(nowPlayingProvider.notifier).close();
      unawaited(router.push(path));
    }

    Future<void> showInFolder() async {
      final shown = await ref
          .read(libraryActionsProvider.notifier)
          .showInFolder(track.path);
      if (!shown && context.mounted) {
        unawaited(showToast(context, l10n.recentRevealFailed));
      }
    }

    return LumeMenuButton(
      buttonKey: const ValueKey('now-playing-more'),
      tooltip: l10n.nowPlayingMore,
      icon: Icon(LumeIcons.ellipsis, size: 22, color: context.lume.textPrimary),
      entries: [
        // A song opened from outside the library has no playlist entry,
        // album or artist page to go to (docs/07).
        if (!track.isLoose) ...[
          LumeSubmenu(
            id: 'now-playing-playlist',
            label: l10n.musicAddToPlaylist,
            children: [
              LumeMenuItem(
                id: 'now-playing-new-playlist',
                label: '${l10n.musicNewPlaylist}…',
                onSelected: () =>
                    unawaited(addSongsToNewPlaylist(context, ref, songs)),
              ),
              if (playlists.isNotEmpty) const LumeMenuDivider(),
              for (final playlist in playlists)
                LumeMenuItem(
                  id: 'now-playing-playlist-${playlist.id}',
                  label: playlist.name,
                  onSelected: () => unawaited(
                    addSongsToPlaylist(
                      context,
                      ref,
                      songs,
                      playlist.id,
                      playlist.name,
                    ),
                  ),
                ),
            ],
          ),
          const LumeMenuDivider(),
          LumeMenuItem(
            id: 'now-playing-album',
            label: l10n.musicGoToAlbum,
            onSelected: () => goTo('/music/album/${track.albumId}'),
          ),
          LumeMenuItem(
            id: 'now-playing-artist',
            label: l10n.musicGoToArtist,
            onSelected: () => goTo('/music/artist/${track.artistId}'),
          ),
        ],
        LumeMenuItem(
          label: l10n.musicShowInFolder,
          onSelected: () => unawaited(showInFolder()),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.text, this.style);

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: style);
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    color: context.lume.textPrimary,
    disabledColor: context.lume.textTertiary,
    iconSize: 26,
    icon: Icon(icon),
    onPressed: onPressed,
  );
}

/// The big round play button: amber with a dark icon (D-02).
class _PlayButton extends StatelessWidget {
  const _PlayButton({
    required this.playing,
    required this.tooltip,
    required this.onPressed,
  });

  final bool playing;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    color: context.lume.onAccent,
    style: IconButton.styleFrom(
      backgroundColor: context.lume.accent,
      hoverColor: context.lume.accentHover,
      fixedSize: const Size.square(64),
    ),
    icon: Icon(playing ? LumeIcons.pause : LumeIcons.play, size: 28),
    onPressed: onPressed,
  );
}

/// Shuffle and repeat: accent while on, as in the queue's header.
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
  Widget build(BuildContext context) => Semantics(
    toggled: on,
    child: IconButton(
      tooltip: tooltip,
      isSelected: on,
      color: on ? context.lume.accent : context.lume.textSecondary,
      style: IconButton.styleFrom(
        backgroundColor: on ? context.lume.accentMuted : null,
      ),
      icon: Icon(icon, size: 20),
      onPressed: onPressed,
    ),
  );
}
