import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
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
    return MenuAnchor(
      controller: _menu,
      consumeOutsideTap: true,
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(context.lume.panel),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LumeRadius.md),
          ),
        ),
      ),
      menuChildren: [
        SubmenuButton(
          key: const ValueKey('video-menu-subtitles'),
          leadingIcon: const Icon(LucideIcons.captions, size: 16),
          menuChildren: _subtitleItems(player, l10n),
          child: Text(l10n.videoMenuSubtitles),
        ),
        SubmenuButton(
          key: const ValueKey('video-menu-audio'),
          leadingIcon: const Icon(LucideIcons.audioLines, size: 16),
          menuChildren: _audioItems(player, l10n),
          child: Text(l10n.videoMenuAudio),
        ),
        SubmenuButton(
          key: const ValueKey('video-menu-speed'),
          leadingIcon: const Icon(LucideIcons.gauge, size: 16),
          menuChildren: [
            for (final speed in speedSteps)
              _choice(
                key: 'video-menu-speed-$speed',
                label: l10n.videoMenuSpeedValue(formatSpeed(speed)),
                selected: (player.speed - speed).abs() < 0.001,
                onPressed: () => _run(() => _controller.setRate(speed)),
              ),
          ],
          child: Text(l10n.videoMenuSpeed),
        ),
        const Divider(height: LumeSpacing.sm),
        MenuItemButton(
          key: const ValueKey('video-menu-screenshot'),
          leadingIcon: const Icon(LucideIcons.camera, size: 16),
          shortcut: const SingleActivator(LogicalKeyboardKey.keyS),
          onPressed: widget.onScreenshot,
          child: Text(l10n.videoMenuScreenshot),
        ),
      ],
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onSecondaryTapUp: (details) =>
            _menu.open(position: details.localPosition),
        child: widget.child,
      ),
    );
  }

  List<Widget> _subtitleItems(PlayerState player, AppLocalizations l10n) {
    final tracks = [
      for (final track in player.tracks.subtitle)
        if (int.tryParse(track.id) != null) track,
    ];
    if (tracks.isEmpty) return [_none(l10n)];
    final selected = player.subtitlesVisible ? player.selectedSubtitleId : 'no';
    Future<void> pick(int? id) async {
      await _controller.selectSubtitleTrack(id);
      await ref.read(watchSessionProvider.notifier).rememberSubtitles();
    }

    return [
      _choice(
        key: 'video-menu-sub-off',
        label: l10n.videoMenuOff,
        selected: int.tryParse(selected ?? '') == null,
        onPressed: () => _run(() => pick(null)),
      ),
      for (final track in tracks)
        _choice(
          key: 'video-menu-sub-${track.id}',
          label: subtitleTrackLabel(track),
          selected: track.id == selected,
          onPressed: () => _run(() => pick(int.parse(track.id))),
        ),
    ];
  }

  List<Widget> _audioItems(PlayerState player, AppLocalizations l10n) {
    final tracks = [
      for (final track in player.tracks.audio)
        if (int.tryParse(track.id) != null) track,
    ];
    if (tracks.isEmpty) return [_none(l10n)];
    return [
      for (final track in tracks)
        _choice(
          key: 'video-menu-audio-${track.id}',
          label: audioTrackLabel(track),
          selected: track.id == player.selectedAudioId,
          onPressed: () => _run(() async {
            await _controller.selectAudioTrack(int.parse(track.id));
            await ref.read(watchSessionProvider.notifier).rememberAudio();
          }),
        ),
    ];
  }

  Widget _none(AppLocalizations l10n) =>
      MenuItemButton(child: Text(l10n.videoMenuNone));

  /// An item with a check beside the one in use.
  Widget _choice({
    required String key,
    required String label,
    required bool selected,
    required VoidCallback onPressed,
  }) => MenuItemButton(
    key: ValueKey(key),
    leadingIcon: selected
        ? Icon(LucideIcons.check, size: 16, color: context.lume.accent)
        : const SizedBox(width: 16),
    onPressed: onPressed,
    child: Text(label),
  );
}
