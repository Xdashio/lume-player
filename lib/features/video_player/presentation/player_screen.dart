import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:window_manager/window_manager.dart';

/// Video player screen - full window, no rail (docs/07).
///
/// Layers (bottom to top): video, scrims, top bar, control bar, panel, toasts.
/// - Mouse idle 2.5s while playing -> hide chrome + cursor.
/// - Click video = play/pause; double-click = fullscreen; wheel = volume.
class PlayerScreen extends ConsumerStatefulWidget {
  const PlayerScreen({super.key});

  @override
  ConsumerState<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends ConsumerState<PlayerScreen>
    with WidgetsBindingObserver {
  late final VideoController _videoController;
  Timer? _hideTimer;
  bool _chromeVisible = true;
  bool _cursorVisible = true;
  bool _isFullscreen = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    final service = ref.read(playerServiceProvider);
    _videoController = VideoController(service.engine.player);

    _startHideTimer();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _hideTimer?.cancel();
    }
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    const idleTimeout = Duration(milliseconds: 2500);
    _hideTimer = Timer(idleTimeout, () {
      if (mounted && _chromeVisible) {
        setState(() {
          _chromeVisible = false;
          _cursorVisible = false;
        });
      }
    });
  }

  void _showChrome() {
    if (!_chromeVisible || !_cursorVisible) {
      setState(() {
        _chromeVisible = true;
        _cursorVisible = true;
      });
    }
    if (ref.read(playerControllerProvider).playing) {
      _startHideTimer();
    }
  }

  void _onPointerEnter(PointerEnterEvent event) => _showChrome();
  void _onPointerHover(PointerHoverEvent event) => _showChrome();
  void _onPointerExit(PointerExitEvent event) {
    if (ref.read(playerControllerProvider).playing) {
      _startHideTimer();
    }
  }

  void _onTap() {
    // Single click = play/pause
    ref.read(playerServiceProvider).playOrPause();
  }

  void _onDoubleTap() {
    // Double click = fullscreen
    _toggleFullscreen();
  }

  Future<void> _toggleFullscreen() async {
    try {
      _isFullscreen = !_isFullscreen;
      await windowManager.setFullScreen(_isFullscreen);
    } catch (_) {
      _isFullscreen = !_isFullscreen; // revert on failure
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(playerControllerProvider);
    final l10n = AppLocalizations.of(context);
    final title = controller.isLoaded ? l10n.screenVideoPlayer : 'Lume';

    return MouseRegion(
      onEnter: _onPointerEnter,
      onHover: _onPointerHover,
      onExit: _onPointerExit,
      cursor: _cursorVisible
          ? SystemMouseCursors.basic
          : SystemMouseCursors.none,
      child: Listener(
        onPointerDown: (_) => _showChrome(),
        child: Scaffold(
          backgroundColor: LumeColors.bg,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Layer 1: Video surface
              _buildVideoLayer(),

              // Layer 2: Scrims (top + bottom gradients)
              if (_chromeVisible) _buildScrims(),

              // Layer 3: Top bar
              if (_chromeVisible) _buildTopBar(context, title),

              // Layer 4: Control bar (bottom) - placeholder for P1-04
              if (_chromeVisible) _buildControlBarPlaceholder(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVideoLayer() {
    return GestureDetector(
      onTap: _onTap,
      onDoubleTap: _onDoubleTap,
      behavior: HitTestBehavior.opaque,
      child: Video(
        controller: _videoController,
      ),
    );
  }

  Widget _buildScrims() {
    return IgnorePointer(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Top scrim
          Align(
            alignment: Alignment.topCenter,
            child: Container(
              height: 180,
              decoration: const BoxDecoration(
                gradient: LumeColors.scrimTop,
              ),
            ),
          ),
          // Bottom scrim
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              height: 180,
              decoration: const BoxDecoration(
                gradient: LumeColors.scrimBottom,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, String title) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LumeSpacing.lg,
          vertical: LumeSpacing.md,
        ),
        child: Row(
          children: [
            // Back arrow
            _TopBarButton(
              icon: Icons.arrow_back,
              onPressed: () => context.go('/home'),
              tooltip: 'Back',
            ),
            const Spacer(),
            // Centered title
            Text(
              title,
              style: LumeType.title.copyWith(color: LumeColors.textPrimary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Spacer(),
            // Right side — empty in v1 (no cast)
            const SizedBox(width: 48), // balance back button
          ],
        ),
      ),
    );
  }

  Widget _buildControlBarPlaceholder() {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.only(bottom: LumeSpacing.lg),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: LumeSpacing.lg,
              vertical: LumeSpacing.md,
            ),
            decoration: BoxDecoration(
              color: LumeColors.panel,
              borderRadius: BorderRadius.circular(LumeRadius.lg),
              border: Border.all(color: LumeColors.panelBorder),
              boxShadow: LumeElevation.panel,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.play_arrow,
                  color: LumeColors.textSecondary,
                  size: 22,
                ),
                const SizedBox(width: LumeSpacing.md),
                Text(
                  'Control bar — P1-04',
                  style: LumeType.body.copyWith(
                    color: LumeColors.textSecondary,
                  ),
                ),
                const SizedBox(width: LumeSpacing.md),
                const Icon(
                  Icons.fullscreen,
                  color: LumeColors.textSecondary,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Top bar button with hover circle (docs/06 — Control bar).
class _TopBarButton extends StatelessWidget {
  const _TopBarButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(LumeRadius.pill),
          child: AnimatedContainer(
            duration: LumeMotion.fast,
            curve: LumeMotion.fastCurve,
            padding: const EdgeInsets.all(LumeSpacing.sm),
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.transparent,
            ),
            child: Icon(
              icon,
              color: LumeColors.textPrimary,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }
}
