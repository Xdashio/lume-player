import 'dart:async';

import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/widgets/control_button.dart';
import 'package:lume/features/video_player/presentation/widgets/seek_bar.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

/// The video in the mini-player window (P8-01, docs/07 — Mini-player).
///
/// - The video fills the window; a click plays or pauses, a drag moves the
///   window, a double-click goes back to the full window.
/// - Hover shows play/pause, the seek bar, restore (↗) and close.
/// - The window has no frame, so its edges resize it.
class MiniPlayerView extends StatefulWidget {
  const MiniPlayerView({
    required this.state,
    required this.video,
    required this.onPlayPause,
    required this.onSeek,
    required this.onRestore,
    required this.onClose,
    this.subtitles,
    this.onStartDrag,
    this.resizable = true,
    super.key,
  });

  final PlayerState state;

  /// The video surface.
  final Widget video;

  /// Subtitles over the video, if any.
  final Widget? subtitles;
  final VoidCallback onPlayPause;
  final ValueChanged<Duration> onSeek;

  /// Back to the full window (↗, double-click, Esc, P).
  final VoidCallback onRestore;

  /// Stops the video and closes the mini-player.
  final VoidCallback onClose;

  /// Starts moving the window with the pointer. Defaults to window_manager.
  final VoidCallback? onStartDrag;

  /// Whether the window edges resize it. Off in tests.
  final bool resizable;

  @override
  State<MiniPlayerView> createState() => _MiniPlayerViewState();
}

class _MiniPlayerViewState extends State<MiniPlayerView> {
  bool _hovered = false;

  void _startDrag() {
    final drag = widget.onStartDrag;
    if (drag != null) {
      drag();
    } else {
      unawaited(windowManager.startDragging());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fade = LumeMotion.durationOf(context, LumeMotion.base);
    final state = widget.state;

    final content = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onHover: (_) {
        if (!_hovered) setState(() => _hovered = true);
      },
      onExit: (_) => setState(() => _hovered = false),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(
            color: LumeColors.bg,
            child: GestureDetector(
              key: const ValueKey('mini-video'),
              behavior: HitTestBehavior.opaque,
              onTap: widget.onPlayPause,
              onDoubleTap: widget.onRestore,
              onPanStart: (_) => _startDrag(),
              child: widget.video,
            ),
          ),
          if (widget.subtitles case final subtitles?) subtitles,
          IgnorePointer(
            ignoring: !_hovered,
            child: AnimatedOpacity(
              key: const ValueKey('mini-controls'),
              opacity: _hovered ? 1 : 0,
              duration: fade,
              curve: LumeMotion.baseCurve,
              child: _Controls(
                state: state,
                l10n: l10n,
                onPlayPause: widget.onPlayPause,
                onSeek: widget.onSeek,
                onRestore: widget.onRestore,
                onClose: widget.onClose,
              ),
            ),
          ),
        ],
      ),
    );

    if (!widget.resizable) return content;
    return DragToResizeArea(resizeEdgeSize: 6, child: content);
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.state,
    required this.l10n,
    required this.onPlayPause,
    required this.onSeek,
    required this.onRestore,
    required this.onClose,
  });

  final PlayerState state;
  final AppLocalizations l10n;
  final VoidCallback onPlayPause;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onRestore;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x99000000),
                  Color(0x00000000),
                  Color(0x00000000),
                  Color(0xB3000000),
                ],
                stops: [0, 0.35, 0.6, 1],
              ),
            ),
          ),
        ),
        Positioned(
          top: LumeSpacing.xs,
          right: LumeSpacing.xs,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ControlButton(
                key: const ValueKey('mini-restore'),
                icon: LucideIcons.squareArrowOutUpRight,
                tooltip: l10n.miniPlayerRestore,
                onPressed: onRestore,
              ),
              ControlButton(
                key: const ValueKey('mini-close'),
                icon: LucideIcons.x,
                tooltip: l10n.miniPlayerClose,
                onPressed: onClose,
              ),
            ],
          ),
        ),
        // A dark disc keeps the button readable over a bright picture.
        Center(
          child: DecoratedBox(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Color(0x8C000000),
            ),
            child: Padding(
              padding: const EdgeInsets.all(LumeSpacing.xs),
              child: ControlButton(
                key: const ValueKey('mini-play'),
                icon: state.playing ? LucideIcons.pause : LucideIcons.play,
                tooltip: state.playing ? l10n.playerPause : l10n.playerPlay,
                onPressed: onPlayPause,
              ),
            ),
          ),
        ),
        Positioned(
          left: LumeSpacing.md,
          right: LumeSpacing.md,
          bottom: LumeSpacing.sm,
          child: SeekBar(
            position: state.position,
            duration: state.duration,
            buffered: state.buffered,
            onSeek: onSeek,
          ),
        ),
      ],
    );
  }
}
