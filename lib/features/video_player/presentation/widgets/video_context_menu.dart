import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/track_labels.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show formatSpeed;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

/// Right-click on the video (docs/08 — Mouse): subtitles, audio, speed,
/// then Fullscreen, Mini-player and Always on top, then Sync subtitles to
/// audio, Screenshot and Show in folder (UX-03).
class VideoContextMenu extends ConsumerStatefulWidget {
  const VideoContextMenu({
    required this.child,
    required this.onScreenshot,
    this.isFullscreen = false,
    this.onToggleFullscreen,
    this.onMiniPlayer,
    this.alwaysOnTop = false,
    this.onToggleAlwaysOnTop,
    this.onSyncToAudio,
    this.onShowInFolder,
    super.key,
  });

  final Widget child;

  /// Saves a screenshot, as the S key does.
  final VoidCallback onScreenshot;

  /// Whether the window is fullscreen now: the item reads Exit fullscreen.
  final bool isFullscreen;
  final VoidCallback? onToggleFullscreen;
  final VoidCallback? onMiniPlayer;

  /// Whether the window stays over others now (ticked).
  final bool alwaysOnTop;
  final VoidCallback? onToggleAlwaysOnTop;

  /// Opens the panel on Sync to audio.
  final VoidCallback? onSyncToAudio;

  /// Shows the video in the file manager; null for a stream.
  final VoidCallback? onShowInFolder;

  @override
  ConsumerState<VideoContextMenu> createState() => _VideoContextMenuState();
}

class _VideoContextMenuState extends ConsumerState<VideoContextMenu> {
  final _menu = MenuController();

  PlayerController get _controller =>
      ref.read(playerControllerProvider.notifier);

  void _run(Future<void> Function() action) => unawaited(action());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final player = ref.watch(playerControllerProvider);
    return LumeContextMenu(
      controller: _menu,
      entries: [
        LumeSubmenu(
          id: 'video-menu-subtitles',
          icon: LumeIcons.captions,
          label: l10n.videoMenuSubtitles,
          children: _subtitleItems(player, l10n),
        ),
        LumeSubmenu(
          id: 'video-menu-audio',
          icon: LumeIcons.audioLines,
          label: l10n.videoMenuAudio,
          children: _audioItems(player, l10n),
        ),
        LumeSubmenu(
          id: 'video-menu-speed',
          icon: LumeIcons.gauge,
          label: l10n.videoMenuSpeed,
          children: [
            for (final speed in speedSteps)
              LumeMenuItem(
                id: 'video-menu-speed-$speed',
                label: l10n.videoMenuSpeedValue(formatSpeed(speed)),
                selected: (player.speed - speed).abs() < 0.001,
                onSelected: () => _run(() => _controller.setRate(speed)),
              ),
          ],
        ),
        const LumeMenuDivider(),
        if (widget.onToggleFullscreen case final toggle?)
          LumeMenuItem(
            id: 'video-menu-fullscreen',
            icon: widget.isFullscreen ? LumeIcons.minimize : LumeIcons.maximize,
            shortcut: const SingleActivator(LogicalKeyboardKey.keyF),
            label: widget.isFullscreen
                ? l10n.videoMenuExitFullscreen
                : l10n.videoMenuFullscreen,
            onSelected: toggle,
          ),
        if (widget.onMiniPlayer case final mini?)
          LumeMenuItem(
            id: 'video-menu-mini-player',
            icon: LumeIcons.pictureInPicture2,
            shortcut: const SingleActivator(LogicalKeyboardKey.keyP),
            label: l10n.videoMenuMiniPlayer,
            onSelected: mini,
          ),
        if (widget.onToggleAlwaysOnTop case final onTop?)
          LumeMenuItem(
            id: 'video-menu-always-on-top',
            label: l10n.videoMenuAlwaysOnTop,
            selected: widget.alwaysOnTop,
            onSelected: onTop,
          ),
        const LumeMenuDivider(),
        if (widget.onSyncToAudio case final sync?)
          LumeMenuItem(
            id: 'video-menu-sync',
            icon: LumeIcons.audioLines,
            label: l10n.videoMenuSyncToAudio,
            onSelected: sync,
          ),
        LumeMenuItem(
          id: 'video-menu-screenshot',
          icon: LumeIcons.camera,
          shortcut: const SingleActivator(LogicalKeyboardKey.keyS),
          label: l10n.videoMenuScreenshot,
          onSelected: widget.onScreenshot,
        ),
        if (widget.onShowInFolder case final reveal?)
          LumeMenuItem(
            id: 'video-menu-show-in-folder',
            icon: LumeIcons.folderOpen,
            label: l10n.videoMenuShowInFolder,
            onSelected: reveal,
          ),
      ],
      child: widget.child,
    );
  }

  List<LumeMenuEntry> _subtitleItems(
    PlayerState player,
    AppLocalizations l10n,
  ) {
    final tracks = [
      for (final track in player.tracks.subtitle)
        if (int.tryParse(track.id) != null) track,
    ];
    if (tracks.isEmpty) return [LumeMenuItem(label: l10n.videoMenuNone)];
    final selected = player.subtitlesVisible ? player.selectedSubtitleId : 'no';
    Future<void> pick(int? id) async {
      await _controller.selectSubtitleTrack(id);
      await ref.read(watchSessionProvider.notifier).rememberSubtitles();
    }

    return [
      LumeMenuItem(
        id: 'video-menu-sub-off',
        label: l10n.videoMenuOff,
        selected: int.tryParse(selected ?? '') == null,
        onSelected: () => _run(() => pick(null)),
      ),
      for (final track in tracks)
        LumeMenuItem(
          id: 'video-menu-sub-${track.id}',
          label: subtitleTrackLabel(track),
          selected: track.id == selected,
          onSelected: () => _run(() => pick(int.parse(track.id))),
        ),
    ];
  }

  List<LumeMenuEntry> _audioItems(PlayerState player, AppLocalizations l10n) {
    final tracks = [
      for (final track in player.tracks.audio)
        if (int.tryParse(track.id) != null) track,
    ];
    if (tracks.isEmpty) return [LumeMenuItem(label: l10n.videoMenuNone)];
    return [
      for (final track in tracks)
        LumeMenuItem(
          id: 'video-menu-audio-${track.id}',
          label: audioTrackLabel(track),
          selected: track.id == player.selectedAudioId,
          onSelected: () => _run(() async {
            await _controller.selectAudioTrack(int.parse(track.id));
            await ref.read(watchSessionProvider.notifier).rememberAudio();
          }),
        ),
    ];
  }
}
