import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/tag_style.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/equalizer/application/eq_controller.dart';
import 'package:lume/features/equalizer/presentation/equalizer_dialog.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:lume/features/now_playing/application/right_panel.dart';
import 'package:lume/features/now_playing/presentation/cover_flight.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show isTyping;
import 'package:lume/features/video_player/presentation/widgets/seek_bar.dart';
import 'package:lume/features/video_player/presentation/widgets/volume_button.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

/// Whether shortcuts use ⌘ instead of Ctrl.
bool get _isMac => defaultTargetPlatform == TargetPlatform.macOS;

/// The modifier as shown in tooltips.
String get _mod => _isMac ? '⌘' : 'Ctrl';

/// Where the queue page lives.
const queuePath = queuePagePath;

/// The song's place and length for the bar: the player's while the music
/// is in it, otherwise where the music waits and the song's own length.
({Duration position, Duration duration}) musicProgress(
  MusicPlayback music,
  PlayerState player,
) {
  final track = music.current;
  final length = Duration(milliseconds: track?.durationMs ?? 0);
  if (music.loaded) {
    return (
      // Until the player is back where the music stopped, show that place.
      position: music.resumeAt ?? player.position,
      duration: player.duration > Duration.zero ? player.duration : length,
    );
  }
  return (position: music.resumeAt ?? Duration.zero, duration: length);
}

/// Music mini bar (docs/06 — Mini bar): 72 high at the bottom of every
/// screen but the video player, while there is a song in the queue.
///
/// Art · title and artist (a click opens Now Playing) · shuffle, previous,
/// play/pause, next, repeat · seek with times · volume · equalizer · lyrics
/// (opens Now Playing on Lyrics) · queue · close, while paused. Shuffle and
/// repeat show amber while on (UX-02). A queue put away at launch for being
/// old ([MusicPlayback.hidden]) shows no bar.
class MiniBar extends ConsumerWidget {
  const MiniBar({required this.currentPath, super.key});

  /// The route shown above the bar, so the queue button knows whether the
  /// queue is open.
  final String currentPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final music = ref.watch(musicPlaybackProvider);
    final track = music.current;
    if (track == null || music.hidden) return const SizedBox.shrink();
    final player = ref.watch(playerControllerProvider);
    final controller = ref.read(musicPlaybackProvider.notifier);
    final playerController = ref.read(playerControllerProvider.notifier);
    final l10n = AppLocalizations.of(context);
    final progress = musicProgress(music, player);
    final playing = music.loaded && music.playing;
    final queueOpen = rightPanelFits(MediaQuery.sizeOf(context).width)
        ? ref.watch(rightPanelProvider) == NowPlayingTab.queue
        : currentPath == queuePath;

    void setVolume(double volume) {
      // Moving the slider up from muted unmutes, like an OS mixer.
      if (player.muted && volume > 0) {
        unawaited(playerController.toggleMute());
      }
      unawaited(playerController.setVolume(volume));
    }

    final time = LumeType.mono.copyWith(color: context.lume.textSecondary);
    return Semantics(
      container: true,
      label: l10n.miniBarLabel,
      child: Container(
        height: LumeSizes.miniBar,
        decoration: BoxDecoration(
          color: context.lume.chrome,
          border: Border(top: BorderSide(color: context.lume.divider)),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            // As it narrows the bar sheds parts in steps rather than
            // overflowing: the times under 1100 px; equalizer, shuffle and
            // repeat under 900; then the seek bar and volume (a progress
            // line takes the seek bar's place); then Previous and Lyrics.
            final wide = width >= LumeSizes.miniBarWide;
            final full = width >= LumeSizes.miniBarFull;
            final medium = width >= LumeSizes.miniBarMedium;
            final tight = width < LumeSizes.miniBarTight;
            // Close shows only while paused, so a click can't stop the
            // music. Between 640 and 900 px it takes Lyrics' place, which
            // stay a click away on Now Playing.
            final canClose = !playing;
            final lyrics = !tight && (full || !medium || !canClose);
            final info = _SongInfo(title: track.title, artist: track.artist);
            final row = Padding(
              padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.lg),
              child: Row(
                children: [
                  _expandedIf(
                    !medium,
                    _OpenNowPlaying(
                      tooltip: l10n.nowPlayingOpen,
                      onTap: ref.read(nowPlayingProvider.notifier).open,
                      child: Row(
                        children: [
                          CoverSpot(
                            kind: CoverSpotKind.miniBar,
                            child: AlbumArt(
                              artHash: track.artHash,
                              seed: albumArtSeed(
                                track.album,
                                track.albumArtist,
                              ),
                            ),
                          ),
                          const SizedBox(width: LumeSpacing.md),
                          if (medium)
                            SizedBox(
                              width: wide
                                  ? LumeSizes.miniBarInfo
                                  : LumeSizes.miniBarInfoCompact,
                              child: info,
                            )
                          else
                            Expanded(child: info),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  if (full)
                    _BarButton(
                      icon: LumeIcons.shuffle,
                      tooltip: music.shuffle
                          ? l10n.miniBarShuffleOn(_mod)
                          : l10n.miniBarShuffleOff(_mod),
                      selected: music.shuffle,
                      onPressed: () => unawaited(controller.toggleShuffle()),
                    ),
                  if (!tight)
                    _BarButton(
                      icon: LumeIcons.skipBack,
                      tooltip: l10n.miniBarPrevious(_mod),
                      onPressed: () => unawaited(controller.previous()),
                    ),
                  _BarButton(
                    icon: playing ? LumeIcons.pause : LumeIcons.play,
                    tooltip: playing ? l10n.miniBarPause : l10n.miniBarPlay,
                    filled: true,
                    onPressed: () => unawaited(controller.toggle()),
                  ),
                  _BarButton(
                    icon: LumeIcons.skipForward,
                    tooltip: l10n.miniBarNext(_mod),
                    onPressed: music.hasNext
                        ? () => unawaited(controller.next())
                        : null,
                  ),
                  if (full)
                    _BarButton(
                      icon: music.repeat == QueueRepeat.one
                          ? LumeIcons.repeat1
                          : LumeIcons.repeat,
                      tooltip: switch (music.repeat) {
                        QueueRepeat.off => l10n.miniBarRepeatOff(_mod),
                        QueueRepeat.all => l10n.miniBarRepeatAll(_mod),
                        QueueRepeat.one => l10n.miniBarRepeatOne(_mod),
                      },
                      selected: music.repeat != QueueRepeat.off,
                      onPressed: () => unawaited(controller.cycleRepeat()),
                    ),
                  if (medium) ...[
                    const SizedBox(width: LumeSpacing.lg),
                    if (wide) ...[
                      Text(formatPlaybackTime(progress.position), style: time),
                      const SizedBox(width: LumeSpacing.md),
                    ],
                    Expanded(
                      child: SeekBar(
                        position: progress.position,
                        duration: progress.duration,
                        buffered: music.loaded ? player.buffered : 0,
                        onSeek: (at) => unawaited(controller.seek(at)),
                      ),
                    ),
                    const SizedBox(width: LumeSpacing.md),
                    if (wide) ...[
                      Text(formatPlaybackTime(progress.duration), style: time),
                      const SizedBox(width: LumeSpacing.md),
                    ],
                    VolumeButton(
                      volume: player.volume,
                      muted: player.muted,
                      onToggleMute: () =>
                          unawaited(playerController.toggleMute()),
                      onVolumeChanged: setVolume,
                      alwaysOpen: wide,
                    ),
                  ] else
                    const SizedBox(width: LumeSpacing.xs),
                  if (full)
                    _BarButton(
                      icon: LumeIcons.slidersVertical,
                      tooltip: l10n.miniBarEqualizer(_mod),
                      // Accent while the equalizer is on.
                      selected: ref.watch(
                        eqControllerProvider.select((e) => e.enabled),
                      ),
                      onPressed: () => unawaited(showEqualizerDialog(context)),
                    ),
                  if (lyrics)
                    Builder(
                      builder: (context) {
                        final window = MediaQuery.sizeOf(context).width;
                        final showing = lyricsShowing(ref, window);
                        return _BarButton(
                          icon: LumeIcons.lyrics,
                          tooltip: showing
                              ? l10n.miniBarCloseLyrics(_mod)
                              : l10n.miniBarLyrics(_mod),
                          selected: showing,
                          onPressed: () => toggleLyrics(ref, window),
                        );
                      },
                    ),
                  _BarButton(
                    icon: LumeIcons.listMusic,
                    tooltip: queueOpen
                        ? l10n.miniBarCloseQueue
                        : l10n.miniBarQueue,
                    selected: queueOpen,
                    onPressed: () => toggleQueue(context, ref, currentPath),
                  ),
                  if (canClose)
                    _BarButton(
                      icon: LumeIcons.x,
                      tooltip: l10n.miniBarCloseMusic,
                      onPressed: () => unawaited(closeMusic(context, ref)),
                    ),
                ],
              ),
            );
            if (medium) return row;
            final fraction = progress.duration > Duration.zero
                ? (progress.position.inMilliseconds /
                          progress.duration.inMilliseconds)
                      .clamp(0.0, 1.0)
                : 0.0;
            return Stack(
              children: [
                row,
                // The seek bar's place on a narrow bar: where the song is.
                Positioned(
                  key: const Key('mini-bar-progress'),
                  top: 0,
                  left: 0,
                  right: 0,
                  height: LumeSizes.miniBarProgress,
                  child: FractionallySizedBox(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: fraction,
                    child: ColoredBox(color: context.lume.accent),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Closes the paused music and offers to bring it back.
Future<void> closeMusic(BuildContext context, WidgetRef ref) async {
  final controller = ref.read(musicPlaybackProvider.notifier);
  final l10n = AppLocalizations.of(context);
  // The toast goes up first: once the music closes, this bar is gone.
  unawaited(
    showToast(
      context,
      l10n.miniBarMusicClosed,
      duration: LumeMotion.toastWithAction,
      actions: [
        (
          label: l10n.toastUndo,
          onPressed: () => unawaited(controller.undoClose()),
        ),
      ],
    ),
  );
  await controller.close();
}

Widget _expandedIf(bool expand, Widget child) =>
    expand ? Expanded(child: child) : child;

/// The song's title and artist, one line each.
class _SongInfo extends StatelessWidget {
  const _SongInfo({required this.title, required this.artist});

  final String title;
  final String artist;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: LumeType.bodyStrong.copyWith(color: context.lume.textPrimary),
        ),
        Text(
          artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: LumeType.caption.copyWith(
            color: tagColor(artist, context.lume.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// The art and song name: a click opens Now Playing.
class _OpenNowPlaying extends StatelessWidget {
  const _OpenNowPlaying({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          child: Padding(
            padding: const EdgeInsets.all(LumeSpacing.xs),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
    this.selected = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  /// The play button: an amber circle with a dark icon (D-02).
  final bool filled;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      isSelected: selected,
      onPressed: onPressed,
      color: selected
          ? context.lume.accent
          : filled
          ? context.lume.onAccent
          : context.lume.textPrimary,
      disabledColor: context.lume.textTertiary,
      style: IconButton.styleFrom(
        backgroundColor: filled
            ? context.lume.accent
            : selected
            ? context.lume.accentMuted
            : null,
        hoverColor: filled ? context.lume.accentHover : null,
      ),
      icon: Icon(icon, size: filled ? 18 : 20),
    );
  }
}

// ---------------------------------------------------------------- shortcuts

/// Music keys from docs/08, on every screen with the rail. Text fields keep
/// their own keys, so typing a space in the search box doesn't pause.
///
/// Ctrl+L opens Now Playing on its Lyrics tab, or closes it from there.
class MusicShortcuts extends ConsumerStatefulWidget {
  const MusicShortcuts({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<MusicShortcuts> createState() => _MusicShortcutsState();
}

class _MusicShortcutsState extends ConsumerState<MusicShortcuts> {
  final _focus = FocusNode(debugLabel: 'MusicShortcuts', skipTraversal: true);

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  /// With nothing focused (Home or Settings before a click), keys would go
  /// nowhere; holding focus here lets them reach these shortcuts. Screens
  /// that focus something of their own (Music) keep it.
  void _claimFocus() {
    // A screen's own autofocus settles in a microtask queued during the
    // build, so look after it has.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => scheduleMicrotask(() {
        if (!mounted) return;
        final focused = FocusManager.instance.primaryFocus;
        if (focused == null || focused is FocusScopeNode) {
          _focus.requestFocus();
        }
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    _claimFocus();
    final music = ref.read(musicPlaybackProvider.notifier);
    final player = ref.read(playerControllerProvider.notifier);
    SingleActivator key(LogicalKeyboardKey k) =>
        SingleActivator(k, control: !_isMac, meta: _isMac);

    return Shortcuts(
      shortcuts: {
        const SingleActivator(LogicalKeyboardKey.space): const _MusicKey(
          _MusicKeyAction.playPause,
        ),
        key(LogicalKeyboardKey.arrowRight): const _MusicKey(
          _MusicKeyAction.next,
        ),
        key(LogicalKeyboardKey.arrowLeft): const _MusicKey(
          _MusicKeyAction.previous,
        ),
        key(LogicalKeyboardKey.arrowUp): const _MusicKey(
          _MusicKeyAction.volumeUp,
        ),
        key(LogicalKeyboardKey.arrowDown): const _MusicKey(
          _MusicKeyAction.volumeDown,
        ),
        key(LogicalKeyboardKey.keyS): const _MusicKey(_MusicKeyAction.shuffle),
        key(LogicalKeyboardKey.keyR): const _MusicKey(_MusicKeyAction.repeat),
        key(LogicalKeyboardKey.keyE): const _MusicKey(
          _MusicKeyAction.equalizer,
        ),
        key(LogicalKeyboardKey.keyL): const _MusicKey(_MusicKeyAction.lyrics),
      },
      child: Actions(
        actions: {
          _MusicKey: _MusicKeyHandler(
            hasMusic: () => ref.read(musicPlaybackProvider).current != null,
            run: (action) => unawaited(switch (action) {
              _MusicKeyAction.playPause => music.toggle(),
              _MusicKeyAction.next => music.next(),
              _MusicKeyAction.previous => music.previous(),
              _MusicKeyAction.volumeUp => player.changeVolume(5),
              _MusicKeyAction.volumeDown => player.changeVolume(-5),
              _MusicKeyAction.shuffle => music.toggleShuffle(),
              _MusicKeyAction.repeat => music.cycleRepeat(),
              _MusicKeyAction.equalizer => showEqualizerDialog(context),
              _MusicKeyAction.lyrics => Future.sync(
                () => toggleLyrics(ref, MediaQuery.sizeOf(context).width),
              ),
            }),
          ),
        },
        child: Focus(focusNode: _focus, child: widget.child),
      ),
    );
  }
}

enum _MusicKeyAction {
  playPause,
  next,
  previous,
  volumeUp,
  volumeDown,
  shuffle,
  repeat,
  equalizer,
  lyrics,
}

class _MusicKey extends Intent {
  const _MusicKey(this.action);
  final _MusicKeyAction action;
}

/// Runs a music key unless a text box has focus or nothing is queued; the
/// key then goes on to whatever else wants it.
class _MusicKeyHandler extends Action<_MusicKey> {
  _MusicKeyHandler({required this.hasMusic, required this.run});

  final bool Function() hasMusic;
  final void Function(_MusicKeyAction action) run;

  @override
  bool isEnabled(_MusicKey intent) => hasMusic() && !isTyping();

  @override
  void invoke(_MusicKey intent) => run(intent.action);
}
