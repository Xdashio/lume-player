import 'dart:async';

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/services/settings_service.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

/// Mini-player size when none was saved yet (docs/07 — Mini-player).
const miniPlayerSize = Size(400, 225);

/// The mini-player can't be dragged smaller than this.
const miniPlayerMinSize = Size(240, 135);

/// Gap between a new mini-player and the corner of the full window.
const miniPlayerMargin = 24.0;

/// The window calls the mini-player needs. Tests use a fake.
abstract interface class PlayerWindow {
  Future<Rect> getBounds();
  Future<void> setBounds(Rect bounds);
  Future<bool> isFullScreen();
  Future<void> setFullScreen(bool value);
  Future<void> setAlwaysOnTop(bool value);

  /// No title bar or frame while true.
  Future<void> setFrameless(bool value);
  Future<void> setMinimumSize(Size size);

  /// The usable part (no panels or docks) of the screen the window is on,
  /// or null when it can't be read.
  Future<Rect?> screenArea();
}

/// [PlayerWindow] on the real window, through window_manager.
class WindowManagerPlayerWindow implements PlayerWindow {
  const WindowManagerPlayerWindow();

  @override
  Future<Rect> getBounds() => windowManager.getBounds();

  @override
  Future<void> setBounds(Rect bounds) => windowManager.setBounds(bounds);

  @override
  Future<bool> isFullScreen() => windowManager.isFullScreen();

  @override
  Future<void> setFullScreen(bool value) => windowManager.setFullScreen(value);

  @override
  Future<void> setAlwaysOnTop(bool value) =>
      windowManager.setAlwaysOnTop(value);

  @override
  Future<void> setFrameless(bool value) => windowManager.setTitleBarStyle(
    value ? TitleBarStyle.hidden : TitleBarStyle.normal,
    windowButtonVisibility: !value,
  );

  @override
  Future<void> setMinimumSize(Size size) => windowManager.setMinimumSize(size);

  @override
  Future<Rect?> screenArea() async {
    try {
      final window = await windowManager.getBounds();
      final displays = await screenRetriever.getAllDisplays();
      final areas = [
        for (final display in displays)
          (display.visiblePosition ?? Offset.zero) &
              (display.visibleSize ?? display.size),
      ];
      for (final area in areas) {
        if (area.contains(window.center)) return area;
      }
      final primary = await screenRetriever.getPrimaryDisplay();
      return (primary.visiblePosition ?? Offset.zero) &
          (primary.visibleSize ?? primary.size);
    } on Object catch (_) {
      return null;
    }
  }
}

final playerWindowProvider = Provider<PlayerWindow>(
  (ref) => const WindowManagerPlayerWindow(),
);

/// Where a new mini-player goes: the saved place if there is one, else
/// 400×225 in the bottom-right corner of the [screen] the window is on
/// (UX-03), or of the full window when the screen is unknown.
Rect miniPlayerBoundsFor(Rect full, MiniPlayerBounds? saved, {Rect? screen}) {
  final corner = screen ?? full;
  if (saved != null &&
      saved.width >= miniPlayerMinSize.width &&
      saved.height >= miniPlayerMinSize.height) {
    final place = Rect.fromLTWH(saved.x, saved.y, saved.width, saved.height);
    // A place on a screen that is gone (unplugged monitor) is skipped.
    if (screen == null || screen.overlaps(place)) return place;
  }
  return Rect.fromLTWH(
    corner.right - miniPlayerSize.width - miniPlayerMargin,
    corner.bottom - miniPlayerSize.height - miniPlayerMargin,
    miniPlayerSize.width,
    miniPlayerSize.height,
  );
}

/// Mini-player mode (P8-01, docs/07): a small always-on-top window without
/// a frame. Entering keeps the full window's place; leaving puts the window
/// back there and saves the mini-player's place (`ui.miniPlayerBounds`).
///
/// The state is whether the mini-player is on.
class MiniPlayerController extends Notifier<bool> {
  Rect? _full;
  bool _wasFullscreen = false;
  bool _busy = false;

  @override
  bool build() => false;

  /// Whether the mini-player is on, for callers outside a build.
  bool get isOn => state;

  PlayerWindow get _window => ref.read(playerWindowProvider);

  /// Turns the mini-player on or off.
  Future<void> toggle() => state ? exit() : enter();

  /// Shrinks the window into the mini-player.
  Future<void> enter() async {
    if (state || _busy) return;
    _busy = true;
    try {
      final window = _window;
      _wasFullscreen = await window.isFullScreen();
      if (_wasFullscreen) await window.setFullScreen(false);
      final full = await window.getBounds();
      _full = full;
      final saved =
          (await ref.read(settingsServiceProvider).getMiniPlayerBounds())
              .valueOrNull;
      final screen = await window.screenArea();
      state = true;
      await window.setFrameless(true);
      await window.setMinimumSize(miniPlayerMinSize);
      await window.setBounds(miniPlayerBoundsFor(full, saved, screen: screen));
      await window.setAlwaysOnTop(true);
    } finally {
      _busy = false;
    }
  }

  /// Puts the full window back where it was. Returns whether it was
  /// fullscreen before, so the caller can go back to that.
  Future<bool> exit() async {
    if (!state || _busy) return false;
    _busy = true;
    try {
      final window = _window;
      await remember();
      await window.setAlwaysOnTop(false);
      await window.setMinimumSize(Size.zero);
      await window.setFrameless(false);
      final full = _full;
      if (full != null) await window.setBounds(full);
      state = false;
      final wasFullscreen = _wasFullscreen;
      _wasFullscreen = false;
      return wasFullscreen;
    } finally {
      _busy = false;
    }
  }

  /// Saves where the mini-player is now, so the next one opens there.
  Future<void> remember() async {
    if (!state) return;
    final b = await _window.getBounds();
    if (b.width < miniPlayerMinSize.width ||
        b.height < miniPlayerMinSize.height) {
      return;
    }
    await ref
        .read(settingsServiceProvider)
        .setMiniPlayerBounds(
          MiniPlayerBounds(
            x: b.left,
            y: b.top,
            width: b.width,
            height: b.height,
          ),
        );
  }
}

final miniPlayerProvider = NotifierProvider<MiniPlayerController, bool>(
  MiniPlayerController.new,
);
