import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/shell/nav_history.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/scrim.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/home/application/recent_controller.dart'
    show fileManagerProvider;
import 'package:lume/features/open_files/presentation/file_drop_target.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/video_player/application/folder_playlist.dart';
import 'package:lume/features/video_player/application/mini_player.dart';
import 'package:lume/features/video_player/application/screenshots.dart';
import 'package:lume/features/video_player/application/sleep_timer.dart';
import 'package:lume/features/video_player/application/subtitle_style.dart';
import 'package:lume/features/video_player/presentation/panel/audio_page.dart'
    show formatAudioDelay, outputName;
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_home.dart';
import 'package:lume/features/video_player/presentation/panel/subtitle_sync_page.dart';
import 'package:lume/features/video_player/presentation/panel/subtitles_page.dart';
import 'package:lume/features/video_player/presentation/widgets/auto_hide.dart';
import 'package:lume/features/video_player/presentation/widgets/control_bar.dart';
import 'package:lume/features/video_player/presentation/widgets/end_screen.dart';
import 'package:lume/features/video_player/presentation/widgets/mini_player_view.dart';
import 'package:lume/features/video_player/presentation/widgets/open_failed_view.dart';
import 'package:lume/features/video_player/presentation/widgets/player_osd.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart';
import 'package:lume/features/video_player/presentation/widgets/player_top_bar.dart';
import 'package:lume/features/video_player/presentation/widgets/subtitle_overlay.dart';
import 'package:lume/features/video_player/presentation/widgets/video_context_menu.dart';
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
/// - Click video = play/pause; double-click = fullscreen; wheel = volume;
///   right-click = [VideoContextMenu].
/// - N / Shift+N: next or previous video in the folder; an episode moves on
///   to the next by itself ([FolderPlaylist]). S saves a screenshot.
/// - Keys and the top-left note: [PlayerShortcuts], [PlayerOsd] (docs/08).
/// - Gear button or G opens the [FloatingPanel]; Esc, a click outside it or
///   the gear again closes it (docs/06).
/// - P or the control bar button shrinks the window into the mini-player
///   ([MiniPlayerView], P8-01); P, Esc or ↗ brings the full window back.
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen>
    with WindowListener {
  late final VideoController _videoController;
  late final MiniPlayerController _mini;
  Timer? _rememberMini;
  final _osd = OsdController();
  bool _isFullscreen = false;
  bool _panelOpen = false;
  bool _alwaysOnTop = false;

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
    _mini = ref.read(miniPlayerProvider.notifier);
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _rememberMini?.cancel();
    // Leaving the player (a new file, Home) brings the full window back.
    if (_mini.isOn) unawaited(_mini.exit());
    _osd.dispose();
    super.dispose();
  }

  // Saves the mini-player's place soon after it is moved or resized.
  void _onMiniMoved() {
    if (!_mini.isOn) return;
    _rememberMini?.cancel();
    _rememberMini = Timer(
      const Duration(milliseconds: 400),
      () => unawaited(_mini.remember()),
    );
  }

  @override
  void onWindowMoved() => _onMiniMoved();

  @override
  void onWindowResized() => _onMiniMoved();

  /// P, the control bar button, ↗ and Esc: the mini-player on or off.
  Future<void> _toggleMiniPlayer() async {
    try {
      if (_mini.isOn) {
        final wasFullscreen = await _mini.exit();
        if (wasFullscreen && mounted) await _toggleFullscreen();
      } else {
        setState(() {
          _panelOpen = false;
          // The mini-player leaves fullscreen itself.
          _isFullscreen = false;
        });
        await _mini.enter();
      }
    } on Object catch (_) {
      // Window manager unavailable (e.g. tests): stay as we are.
    }
  }

  /// The mini-player's close button: full window back, video stopped.
  Future<void> _closeMiniPlayer() async {
    try {
      await _mini.exit();
    } on Object catch (_) {
      // Window manager unavailable: still leave.
    }
    await _leave();
  }

  Future<void> _toggleFullscreen() async {
    if (_mini.isOn) return;
    final next = !_isFullscreen;
    try {
      await windowManager.setFullScreen(next);
      if (mounted) setState(() => _isFullscreen = next);
    } on Object catch (_) {
      // Window manager unavailable (e.g. tests): stay as we are.
    }
  }

  /// Back: the video stops (its place is saved) and the page shown before
  /// the player comes back (Home when there was none). Without the stop its
  /// sound went on playing behind it.
  Future<void> _leave() async {
    if (_isFullscreen) await _toggleFullscreen();
    await _controller.stopVideo();
    if (mounted) leaveToPreviousPage(ref, context);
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

  /// S key and the right-click menu: saves the frame to `<Pictures>/Lume`
  /// and offers to show it.
  void _takeScreenshot() {
    unawaited(() async {
      final path = await ref.read(screenshotTakerProvider).take();
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (path == null) {
        unawaited(showToast(context, l10n.screenshotFailed));
        return;
      }
      unawaited(
        showToast(
          context,
          l10n.screenshotSaved,
          actions: [
            (
              label: l10n.screenshotShowInFolder,
              onPressed: () =>
                  unawaited(ref.read(fileManagerProvider).reveal(path)),
            ),
          ],
        ),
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
    // Lets mpv draw styled ASS and image subtitles (P3-04), and keeps the
    // folder playlist listening for the end of an episode.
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

    final mini = ref.watch(miniPlayerProvider);
    return PlayerShortcuts(
      onMessage: _osd.show,
      onToggleFullscreen: () => unawaited(_toggleFullscreen()),
      isFullscreen: _isFullscreen,
      isPanelOpen: _panelOpen,
      onTogglePanel: mini ? null : _togglePanel,
      isMiniPlayer: mini,
      onToggleMiniPlayer: () => unawaited(_toggleMiniPlayer()),
      onScreenshot: _takeScreenshot,
      child: mini
          ? _buildMiniPlayer(player, l10n)
          : _buildScreen(player, l10n, fade),
    );
  }

  Widget _buildMiniPlayer(PlayerState player, AppLocalizations l10n) {
    return Scaffold(
      backgroundColor: LumeColors.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          MiniPlayerView(
            state: player,
            video: _buildVideo(player),
            subtitles: _buildSubtitles(player, l10n, aboveControls: false),
            onPlayPause: () => unawaited(_controller.playOrPause()),
            onSeek: (position) => unawaited(_controller.seek(position)),
            onRestore: () => unawaited(_toggleMiniPlayer()),
            onClose: () => unawaited(_closeMiniPlayer()),
          ),
          PlayerOsd(controller: _osd),
        ],
      ),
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

  /// Control bar ⏮ ⏭: the video before or after this one, as N and
  /// Shift+N do.
  void _step({required bool next}) {
    unawaited(() async {
      final step = await ref
          .read(folderPlaylistProvider.notifier)
          .step(next: next);
      final path = step.path;
      if (!mounted || path == null) return;
      final l10n = AppLocalizations.of(context);
      final name = videoName(l10n, path);
      _osd.show(next ? l10n.osdNextVideo(name) : l10n.osdPreviousVideo(name));
    }());
  }

  /// End screen Replay: from the start again.
  void _replay() {
    unawaited(() async {
      await _controller.seek(Duration.zero);
      await _controller.play();
    }());
  }

  /// Right-click Always on top.
  Future<void> _toggleAlwaysOnTop() async {
    final next = !_alwaysOnTop;
    try {
      await windowManager.setAlwaysOnTop(next);
      if (mounted) setState(() => _alwaysOnTop = next);
    } on Object catch (_) {
      // Window manager unavailable (e.g. tests): stay as we are.
    }
  }

  /// Right-click Show in folder: the video in the file manager.
  void _showInFolder(String media) {
    final path = media.startsWith('file://')
        ? Uri.parse(media).toFilePath()
        : media;
    unawaited(ref.read(fileManagerProvider).reveal(path));
  }

  Widget _buildScreen(
    PlayerState player,
    AppLocalizations l10n,
    Duration fade,
  ) {
    final end = ref.watch(folderPlaylistProvider);
    final ended = end != null && end.media == player.media;
    return AutoHide(
      // Controls stay up while the panel is open.
      active: player.playing && !_panelOpen && !player.openFailed,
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

              // The file couldn't be played (P8-06): say so instead of a
              // black screen, with a way out.
              if (player.openFailed)
                OpenFailedView(
                  fileName: failedFileName(player.media),
                  onOpenAnother: () =>
                      unawaited(pickAndOpenFiles(context, ref)),
                  onBack: () => leaveToPreviousPage(ref, context),
                ),

              // The video played to its end (UX-03): Replay, the next one.
              if (ended && !player.openFailed)
                EndScreen(
                  end: end,
                  onReplay: _replay,
                  onNext: () => unawaited(
                    ref.read(folderPlaylistProvider.notifier).playNext(),
                  ),
                  onCancel: ref
                      .read(folderPlaylistProvider.notifier)
                      .cancelUpNext,
                  onBack: () => unawaited(_leave()),
                ),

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
                        onBack: _leave,
                        title: ended ? null : pausedTitle(player, l10n),
                      ),
                      // Nothing to control when the file can't play.
                      if (!player.openFailed) _buildControlBar(player),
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
                      PanelStart.sync => subtitleSyncPage(l10n),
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
      child: VideoContextMenu(
        onScreenshot: _takeScreenshot,
        isFullscreen: _isFullscreen,
        onToggleFullscreen: () => unawaited(_toggleFullscreen()),
        onMiniPlayer: () => unawaited(_toggleMiniPlayer()),
        alwaysOnTop: _alwaysOnTop,
        onToggleAlwaysOnTop: () => unawaited(_toggleAlwaysOnTop()),
        onSyncToAudio: () => setState(() {
          _panelOpen = true;
          _panelStart = PanelStart.sync;
        }),
        onShowInFolder: isLocalFile(player.media)
            ? () => _showInFolder(player.media!)
            : null,
        child: GestureDetector(
          onTap: () => unawaited(_controller.playOrPause()),
          onDoubleTap: () => unawaited(_toggleFullscreen()),
          behavior: HitTestBehavior.opaque,
          child: _buildVideo(player),
        ),
      ),
    );
  }

  // Lume draws the subtitles itself (SubtitleOverlay).
  Widget _buildVideo(PlayerState player) => Video(
    controller: _videoController,
    controls: null,
    fit: switch (player.zoom) {
      ZoomMode.original => BoxFit.contain,
      ZoomMode.fill => BoxFit.cover,
      ZoomMode.stretch => BoxFit.fill,
    },
    subtitleViewConfiguration: const SubtitleViewConfiguration(visible: false),
  );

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
              child: LumeScrim(gradient: LumeColors.scrimTop),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: LumeSizes.scrimHeight,
              width: double.infinity,
              child: LumeScrim(gradient: LumeColors.scrimBottom),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlBar(PlayerState player) {
    final neighbours = ref.watch(videoNeighboursProvider);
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
          onMiniPlayer: () => unawaited(_toggleMiniPlayer()),
          onPrevious: neighbours.previous ? () => _step(next: false) : null,
          onNext: neighbours.next ? () => _step(next: true) : null,
          subtitlesActive: _panelOpen && _panelStart == PanelStart.subtitles,
          settingsActive: _panelOpen && _panelStart == PanelStart.home,
        ),
      ),
    );
  }
}

/// The page the floating panel opens on: the gear's home, the CC
/// button's Subtitles, or Sync to audio from the right-click menu.
enum PanelStart { home, subtitles, sync }

/// The panel after a press of the button for [pressed] while it shows
/// [open] (`null` = closed): the same button closes it, the other button
/// switches it to its page (P8-08). Returns `null` when the panel closes.
PanelStart? panelAfterPress(PanelStart? open, PanelStart pressed) =>
    open == pressed ? null : pressed;

/// Whether [media] is a file on this computer (a path or file:// URI), so
/// Show in folder can find it. Streams and URLs aren't.
bool isLocalFile(String? media) {
  if (media == null || media.isEmpty) return false;
  final scheme = RegExp('^([a-zA-Z][a-zA-Z0-9+.-]+)://').firstMatch(media);
  return scheme == null || scheme.group(1)!.toLowerCase() == 'file';
}
