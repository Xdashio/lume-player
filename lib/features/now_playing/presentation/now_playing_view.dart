import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/lume_slider.dart';
import 'package:lume/data/db/database.dart' show Track;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/mini_bar.dart'
    show musicProgress;
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:lume/features/now_playing/presentation/now_playing_panel.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/features/video_player/presentation/widgets/seek_bar.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/cover_art.dart';
import 'package:lume/services/library_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

/// Shows [NowPlayingView] over the whole shell while it is open and a song
/// is queued. It rises in over [LumeMotion.slow] (docs/06 — Motion), or
/// fades straight in when the OS asks for reduced motion.
class NowPlayingOverlay extends ConsumerWidget {
  const NowPlayingOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A video takes the one player, so Now Playing steps aside for it.
    ref.listen(playerControllerProvider.select((s) => s.mode), (_, mode) {
      if (mode == PlaybackMode.video) {
        ref.read(nowPlayingProvider.notifier).close();
      }
    });
    final open =
        ref.watch(nowPlayingProvider) &&
        ref.watch(musicPlaybackProvider.select((m) => m.current != null));
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: LumeMotion.durationOf(context, LumeMotion.slow),
      switchInCurve: LumeMotion.baseCurve,
      switchOutCurve: LumeMotion.baseCurve.flipped,
      transitionBuilder: (child, animation) {
        final faded = FadeTransition(opacity: animation, child: child);
        if (reduceMotion) return faded;
        return SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(animation),
          child: faded,
        );
      },
      layoutBuilder: (current, previous) =>
          Stack(children: [...previous, ?current]),
      child: open
          ? const NowPlayingView(key: ValueKey('now-playing'))
          : const SizedBox.shrink(),
    );
  }
}

/// Now Playing (docs/07): large art over a blurred copy of it, title,
/// artist and album, seek, controls with shuffle and repeat, and volume.
/// Lyrics and Queue tabs sit on the right ([NowPlayingPanel]), or under
/// the song in a narrow window. Esc or the close button goes back to where
/// the user was.
class NowPlayingView extends ConsumerStatefulWidget {
  const NowPlayingView({super.key});

  /// From this width the tabs sit beside the song, not under it.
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
              _BlurredArt(artHash: track.artHash),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, box) {
                    // Room for the text and controls under the art.
                    final artSize = (box.maxHeight - 340).clamp(120.0, 360.0);
                    if (box.maxWidth >= NowPlayingView.splitWidth) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _Body(
                              track: track,
                              music: music,
                              artSize: artSize,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              0,
                              LumeSpacing.xxl,
                              LumeSpacing.xxl,
                              LumeSpacing.xxl,
                            ),
                            child: SizedBox(
                              width: (box.maxWidth * 0.42).clamp(380.0, 560.0),
                              child: NowPlayingPanel(
                                track: track,
                                music: music,
                              ),
                            ),
                          ),
                        ],
                      );
                    }
                    // Narrow windows: the song, then the tabs below it.
                    return SingleChildScrollView(
                      child: Column(
                        children: [
                          _Body(
                            track: track,
                            music: music,
                            artSize: artSize,
                            scrolls: false,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(
                              LumeSpacing.xxl,
                              0,
                              LumeSpacing.xxl,
                              LumeSpacing.xxl,
                            ),
                            child: SizedBox(
                              height: (box.maxHeight - LumeSpacing.xxxl * 2)
                                  .clamp(360.0, 720.0),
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
              Positioned(
                top: LumeSpacing.lg,
                left: LumeSpacing.lg,
                child: IconButton(
                  tooltip: l10n.nowPlayingClose,
                  color: context.lume.textPrimary,
                  icon: const Icon(LucideIcons.chevronDown, size: 24),
                  onPressed: close,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The album cover stretched over the view, blurred and at 30% opacity.
/// Albums without a cover leave the plain surface.
class _BlurredArt extends ConsumerWidget {
  const _BlurredArt({required this.artHash});

  final String? artHash;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hash = artHash;
    final dir = hash == null ? null : ref.watch(coverArtDirProvider).value;
    if (hash == null || dir == null) return const SizedBox.shrink();
    // A tiny decode stretched over the window with smooth scaling is
    // already blurred, and costs next to nothing. At 30% over the dark
    // surface the text and controls stay clear without a scrim.
    return SizedBox.expand(
      child: Image.file(
        coverFile(dir, hash),
        fit: BoxFit.cover,
        cacheWidth: 8,
        filterQuality: FilterQuality.high,
        opacity: const AlwaysStoppedAnimation(0.3),
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({
    required this.track,
    required this.music,
    required this.artSize,
    this.scrolls = true,
  });

  final Track track;
  final MusicPlayback music;
  final double artSize;

  /// Whether the song scrolls on its own; off when the page around it
  /// scrolls (narrow windows).
  final bool scrolls;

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

    final content = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: LumeSpacing.xxl,
        vertical: LumeSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(LumeRadius.lg),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x80000000),
                      blurRadius: 32,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: AlbumArt(
                  artHash: track.artHash,
                  size: artSize,
                  radius: LumeRadius.lg,
                ),
              ),
              const SizedBox(height: LumeSpacing.xl),
              _Line(
                track.title,
                LumeType.titleL.copyWith(color: context.lume.textPrimary),
              ),
              const SizedBox(height: LumeSpacing.xs),
              _Line(
                track.artist,
                LumeType.bodyStrong.copyWith(color: context.lume.textSecondary),
              ),
              _Line(
                track.album,
                LumeType.body.copyWith(color: context.lume.textTertiary),
              ),
              const SizedBox(height: LumeSpacing.xl),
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
              const SizedBox(height: LumeSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ModeButton(
                    tooltip: music.shuffle
                        ? l10n.queueShuffleOn
                        : l10n.queueShuffleOff,
                    icon: LucideIcons.shuffle,
                    on: music.shuffle,
                    onPressed: () => unawaited(controller.toggleShuffle()),
                  ),
                  const SizedBox(width: LumeSpacing.lg),
                  _ControlButton(
                    icon: LucideIcons.skipBack,
                    tooltip: l10n.miniBarPrevious(_mod(context)),
                    onPressed: () => unawaited(controller.previous()),
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  _PlayButton(
                    playing: playing,
                    tooltip: playing ? l10n.miniBarPause : l10n.miniBarPlay,
                    onPressed: () => unawaited(controller.toggle()),
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  _ControlButton(
                    icon: LucideIcons.skipForward,
                    tooltip: l10n.miniBarNext(_mod(context)),
                    onPressed: music.hasNext
                        ? () => unawaited(controller.next())
                        : null,
                  ),
                  const SizedBox(width: LumeSpacing.lg),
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
                ],
              ),
              const SizedBox(height: LumeSpacing.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    tooltip: player.muted
                        ? l10n.nowPlayingUnmute
                        : l10n.nowPlayingMute,
                    color: context.lume.textSecondary,
                    icon: Icon(
                      player.muted || player.volume <= 0
                          ? LucideIcons.volumeX
                          : player.volume < 50
                          ? LucideIcons.volume1
                          : LucideIcons.volume2,
                      size: 18,
                    ),
                    onPressed: () => unawaited(playerController.toggleMute()),
                  ),
                  SizedBox(
                    width: 200,
                    child: LumeSlider(
                      value: player.muted
                          ? 0
                          : (player.volume / 100).clamp(0.0, 1.0),
                      onChanged: (v) => setVolume(v * 100),
                      semanticLabel: l10n.playerVolume,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!scrolls) return content;
    return Center(child: SingleChildScrollView(child: content));
  }
}

String _mod(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.macOS ? '⌘' : 'Ctrl';

class _Line extends StatelessWidget {
  const _Line(this.text, this.style);

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    textAlign: TextAlign.center,
    style: style,
  );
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

/// The big round play button: a white circle with a dark icon.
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
    color: context.lume.surface,
    style: IconButton.styleFrom(
      backgroundColor: context.lume.textPrimary,
      hoverColor: context.lume.textSecondary,
      fixedSize: const Size.square(64),
    ),
    icon: Icon(playing ? LucideIcons.pause : LucideIcons.play, size: 28),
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
