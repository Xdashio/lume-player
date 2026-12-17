import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/open_files/presentation/file_drop_target.dart';
import 'package:lume/features/video_player/application/sleep_timer.dart';
import 'package:lume/features/video_player/application/subtitle_style.dart';
import 'package:lume/features/video_player/presentation/panel/audio_page.dart'
    show formatAudioDelay, outputName;
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/panel/subtitles_page.dart';
import 'package:lume/features/video_player/presentation/widgets/auto_hide.dart';
import 'package:lume/features/video_player/presentation/widgets/control_bar.dart';
import 'package:lume/features/video_player/presentation/widgets/player_osd.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart';
import 'package:lume/features/video_player/presentation/widgets/player_top_bar.dart';
import 'package:lume/features/video_player/presentation/widgets/subtitle_overlay.dart';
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
/// - Keys and the top-left note: [PlayerShortcuts], [PlayerOsd] (docs/08).
/// - Gear button or G opens the [FloatingPanel]; Esc, a click outside it or
///   the gear again closes it (docs/06).
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen> {
  late final VideoController _videoController;
  final _osd = OsdController();
  bool _isFullscreen = false;
  bool _panelOpen = false;

  /// Which page the panel opened on: the gear opens [PanelStart.home],
  /// the CC button [PanelStart.subtitles] (P8-08).
  PanelStart _panelStart = PanelStart.home;

  PlayerController get _controller =>
      ref.read(playerControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    // The engine made the video output before the first open (see
    // PlayerEngine.videoController); a new one here would miss that file.
    _videoController = ref.read(playerServiceProvider).engine.videoController;
  }

  @override
  void dispose() {
    _osd.dispose();
    super.dispose();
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

  void _togglePanel() => _openPanel(PanelStart.home);

  /// Opens the panel on [start]; pressing the same button again closes it,
  /// the other button switches the panel to its page.
  void _openPanel(PanelStart start) => setState(() {
    final next = panelAfterPress(_panelOpen ? _panelStart : null, start);
    _panelOpen = next != null;
    if (next != null) _panelStart = next;
  });

  void _closePanel() {
    if (_panelOpen) setState(() => _panelOpen = false);
  }

  void _setVolume(double volume) {
    // Moving the slider up from muted unmutes, like an OS mixer.
    if (ref.read(playerControllerProvider).muted && volume > 0) {
      unawaited(_controller.toggleMute());
    }
    unawaited(_controller.setVolume(volume));
  }

  /// Wheel over the video: volume ±5% per notch (docs/08 — Mouse).
  void _onVideoWheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
    final direction = event.scrollDelta.dy < 0 ? 1 : -1;
    GestureBinding.instance.pointerSignalResolver.register(
      event,
      (_) => _changeVolume(direction),
    );
  }

  void _changeVolume(int direction) {
    unawaited(() async {
      await _controller.changeVolume(volumeStep * direction);
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final player = ref.read(playerControllerProvider);
      _osd.show(
        player.muted
            ? l10n.osdMuted
            : l10n.osdVolume('${player.volume.round()}'),
      );
    }());
  }

  /// Skip buttons and the wheel over the seek bar.
  void _seekRelative(int seconds) {
    final l10n = AppLocalizations.of(context);
    _osd.show(
      seconds >= 0
          ? l10n.osdForward('${seconds.abs()}')
          : l10n.osdBack('${seconds.abs()}'),
    );
    unawaited(_controller.seekRelative(seconds));
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerControllerProvider);
    final l10n = AppLocalizations.of(context);
    final fade = LumeMotion.durationOf(context, LumeMotion.base);
    // Lets mpv draw styled ASS and image subtitles (P3-04).
    ref.watch(subtitleRendererProvider);
    ref.listen(sleepTimerProvider, (_, timer) {
      if (timer.fired) _osd.show(l10n.osdSleepPaused);
    });
    // The sound moved to an output with a saved delay: say so (P2-05b).
    ref.listen(playerControllerProvider.select((s) => s.audioOutput), (
      previous,
      output,
    ) {
      final delay = ref.read(playerControllerProvider).outputDelayMs;
      if (previous != null && output != null && output.id != previous.id) {
        if (delay != 0) {
          _osd.show(
            l10n.osdOutputDelay(
              outputName(output, l10n),
              formatAudioDelay(delay),
            ),
          );
        }
      }
    });

    return PlayerShortcuts(
      onMessage: _osd.show,
      onToggleFullscreen: () => unawaited(_toggleFullscreen()),
      isFullscreen: _isFullscreen,
      isPanelOpen: _panelOpen,
      onTogglePanel: _togglePanel,
      child: _buildScreen(player, l10n, fade),
    );
  }

  /// Lume's subtitle layer in the user's style (P3-04). Hidden by the C
  /// key and while mpv draws the track itself (styled ASS, image
  /// subtitles), when the style doesn't apply to it. The style page's
  /// sample line shows while no subtitle is on screen.
  Widget _buildSubtitles(
    PlayerState player,
    AppLocalizations l10n, {
    required bool aboveControls,
  }) {
    final mpvDraws = ref.watch(subtitlesDrawnByMpvProvider);
    final preview =
        ref.watch(subtitleStylePreviewProvider) &&
        !(mpvDraws && player.subtitlesVisible);
    final lumeDraws = player.subtitlesVisible && !mpvDraws;
    if (!lumeDraws && !preview) return const SizedBox.shrink();
    final subtitles = _videoController.player;
    return SubtitleOverlay(
      lines: lumeDraws ? subtitles.stream.subtitle : const Stream.empty(),
      initial: lumeDraws ? subtitles.state.subtitle : const [],
      aboveControls: aboveControls,
      style: ref.watch(subtitleStyleControllerProvider),
      sample: preview ? l10n.panelSubtitleSample : null,
    );
  }

  Widget _buildScreen(
    PlayerState player,
    AppLocalizations l10n,
    Duration fade,
  ) {
    return AutoHide(
      // Controls stay up while the panel is open.
      active: player.playing && !_panelOpen,
      builder: (context, visible) => Scaffold(
        backgroundColor: LumeColors.bg,
        // Drop a video to replace it, a subtitle to load it (docs/07).
        body: FileDropTarget(
          builder: (context, _) => Stack(
            fit: StackFit.expand,
            children: [
              // Layer 1: Video surface
              _buildVideoLayer(player),

              // Subtitles: above the video, lifted over the control bar
              // while it shows. C key hides them.
              _buildSubtitles(player, l10n, aboveControls: visible),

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
                      PlayerTopBar(
                        backTooltip: l10n.playerBack,
                        onBack: () => context.go('/home'),
                        title: pausedTitle(player),
                      ),
                      _buildControlBar(player),
                    ],
                  ),
                ),
              ),

              // Layer 5: floating panel. A click outside it closes it (and
              // doesn't reach the video under it). The control bar stays
              // live, so CC and the gear can close or switch the panel
              // (P8-08).
              if (_panelOpen) ...[
                Positioned.fill(
                  bottom: LumeSizes.controlBar,
                  child: GestureDetector(
                    key: const ValueKey('panel-barrier'),
                    behavior: HitTestBehavior.opaque,
                    onTap: _closePanel,
                  ),
                ),
                Positioned(
                  right: LumeSizes.panelRight,
                  bottom: LumeSizes.controlBar + LumeSizes.panelAboveControls,
                  child: FloatingPanel(
                    key: ValueKey(_panelStart),
                    home: switch (_panelStart) {
                      PanelStart.home => panelHomePage(),
                      PanelStart.subtitles => subtitlesPage(l10n),
                    },
                    semanticLabel: l10n.panelTitle,
                  ),
                ),
              ],

              // Key press notes, top-left (docs/08).
              PlayerOsd(controller: _osd),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVideoLayer(PlayerState player) {
    return Listener(
      onPointerSignal: _onVideoWheel,
      child: GestureDetector(
        onTap: () => unawaited(_controller.playOrPause()),
        onDoubleTap: () => unawaited(_toggleFullscreen()),
        behavior: HitTestBehavior.opaque,
        // Lume draws the subtitles itself (SubtitleOverlay).
        child: Video(
          controller: _videoController,
          controls: null,
          fit: switch (player.zoom) {
            ZoomMode.original => BoxFit.contain,
            ZoomMode.fill => BoxFit.cover,
            ZoomMode.stretch => BoxFit.fill,
          },
          subtitleViewConfiguration: const SubtitleViewConfiguration(
            visible: false,
          ),
        ),
      ),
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
          onSeekRelative: _seekRelative,
          onVolumeChanged: _setVolume,
          onToggleMute: () => unawaited(_controller.toggleMute()),
          onToggleFullscreen: () => unawaited(_toggleFullscreen()),
          onSubtitles: () => _openPanel(PanelStart.subtitles),
          onSettings: _togglePanel,
          subtitlesActive: _panelOpen && _panelStart == PanelStart.subtitles,
          settingsActive: _panelOpen && _panelStart == PanelStart.home,
        ),
      ),
    );
  }
}

/// The page the floating panel opens on.
enum PanelStart { home, subtitles }

/// The panel after a press of the button for [pressed] while it shows
/// [open] (`null` = closed): the same button closes it, the other button
/// switches it to its page (P8-08). Returns `null` when the panel closes.
PanelStart? panelAfterPress(PanelStart? open, PanelStart pressed) =>
    open == pressed ? null : pressed;
