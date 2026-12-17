import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/track_labels.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show formatSpeed;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

/// Right-click on the video (docs/08 — Mouse): subtitles, audio, speed and
/// screenshot. The mini-player item comes with the mini-player (P8-01).
class VideoContextMenu extends ConsumerStatefulWidget {
  const VideoContextMenu({
    required this.child,
    required this.onScreenshot,
    super.key,
  });

  final Widget child;

  /// Saves a screenshot, as the S key does.
  final VoidCallback onScreenshot;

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
          icon: LucideIcons.captions,
          label: l10n.videoMenuSubtitles,
          children: _subtitleItems(player, l10n),
        ),
        LumeSubmenu(
          id: 'video-menu-audio',
          icon: LucideIcons.audioLines,
          label: l10n.videoMenuAudio,
          children: _audioItems(player, l10n),
        ),
        LumeSubmenu(
          id: 'video-menu-speed',
          icon: LucideIcons.gauge,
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
        LumeMenuItem(
          id: 'video-menu-screenshot',
          icon: LucideIcons.camera,
          shortcut: const SingleActivator(LogicalKeyboardKey.keyS),
          label: l10n.videoMenuScreenshot,
          onSelected: widget.onScreenshot,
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
