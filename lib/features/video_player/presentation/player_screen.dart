import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/open_files/presentation/file_drop_target.dart';
import 'package:lume/features/video_player/presentation/widgets/auto_hide.dart';
import 'package:lume/features/video_player/presentation/widgets/control_bar.dart';
import 'package:lume/features/video_player/presentation/widgets/control_button.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:window_manager/window_manager.dart';

/// Video player screen - full window, no rail (docs/07).
///
/// Layers (bottom to top): video, scrims, top bar, control bar, panel, toasts.
/// - Mouse idle 2.5s while playing -> hide chrome + cursor ([AutoHide]).
/// - Click video = play/pause; double-click = fullscreen; wheel = volume.
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  late final VideoController _videoController;
  bool _isFullscreen = false;

  PlayerController get _controller =>
      ref.read(playerControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    // The engine made the video output before the first open (see
    // PlayerEngine.videoController); a new one here would miss that file.
    _videoController = ref.read(playerServiceProvider).engine.videoController;
  }

  Future<void> _toggleFullscreen() async {
    final next = !_isFullscreen;
    try {
      await windowManager.setFullScreen(next);
      if (mounted) setState(() => _isFullscreen = next);
    } on Object catch (_) {
      // Window manager unavailable (e.g. tests): stay as we are.
    }
  }

  void _setVolume(double volume) {
    // Moving the slider up from muted unmutes, like an OS mixer.
    if (ref.read(playerControllerProvider).muted && volume > 0) {
      unawaited(_controller.toggleMute());
    }
    unawaited(_controller.setVolume(volume));
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerControllerProvider);
    final l10n = AppLocalizations.of(context);
    final title = player.isLoaded ? l10n.screenVideoPlayer : 'Lume';
    final fade = LumeMotion.durationOf(context, LumeMotion.base);

    return AutoHide(
      active: player.playing,
      builder: (context, visible) => Scaffold(
        backgroundColor: LumeColors.bg,
        // Drop a video to replace it, a subtitle to load it (docs/07).
        body: FileDropTarget(
          builder: (context, _) => Stack(
            fit: StackFit.expand,
            children: [
              // Layer 1: Video surface
              _buildVideoLayer(),

              // Layers 2-4: scrims, top bar, control bar - fade together.
              IgnorePointer(
                ignoring: !visible,
                child: AnimatedOpacity(
                  opacity: visible ? 1 : 0,
                  duration: fade,
                  curve: LumeMotion.baseCurve,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _buildScrims(),
                      _buildTopBar(context, title),
                      _buildControlBar(player),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVideoLayer() {
    return GestureDetector(
      onTap: () => unawaited(_controller.playOrPause()),
      onDoubleTap: () => unawaited(_toggleFullscreen()),
      behavior: HitTestBehavior.opaque,
      child: Video(controller: _videoController, controls: null),
    );
  }

  Widget _buildScrims() {
    return const IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: LumeSizes.scrimHeight,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: LumeColors.scrimTop),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: LumeSizes.scrimHeight,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: LumeColors.scrimBottom),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, String title) {
    return Align(
      alignment: Alignment.topCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: LumeSpacing.lg,
            vertical: LumeSpacing.md,
          ),
          child: Row(
            children: [
              ControlButton(
                icon: LucideIcons.arrowLeft,
                tooltip: AppLocalizations.of(context).playerBack,
                onPressed: () => context.go('/home'),
              ),
              Expanded(
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: LumeType.title.copyWith(color: LumeColors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Right side empty in v1 (no cast); balances the back button.
              const SizedBox(width: LumeSizes.minHit),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildControlBar(PlayerState player) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        child: ControlBar(
          state: player,
          isFullscreen: _isFullscreen,
          onPlayPause: () => unawaited(_controller.playOrPause()),
          onSeek: (position) => unawaited(_controller.seek(position)),
          onSeekRelative: (seconds) =>
              unawaited(_controller.seekRelative(seconds)),
          onVolumeChanged: _setVolume,
          onToggleMute: () => unawaited(_controller.toggleMute()),
          onToggleFullscreen: () => unawaited(_toggleFullscreen()),
        ),
      ),
    );
  }
}
