import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

/// Keeps the desktop title bar in step with the app theme (P8-07).
///
/// The Linux runner starts with a dark title bar so a dark app never
/// flashes light; this sends the theme's brightness to the window
/// whenever it changes. Placed under `MaterialApp`, so `Theme.of` already
/// reflects `ui.themeMode` and the OS setting.
class WindowBrightnessSync extends StatefulWidget {
  const WindowBrightnessSync({required this.child, super.key});

  final Widget child;

  /// Off in widget tests: there is no native window to talk to.
  @visibleForTesting
  static bool enabled = !Platform.environment.containsKey('FLUTTER_TEST');

  @override
  State<WindowBrightnessSync> createState() => _WindowBrightnessSyncState();
}

class _WindowBrightnessSyncState extends State<WindowBrightnessSync> {
  Brightness? _sent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final brightness = Theme.of(context).brightness;
    if (!WindowBrightnessSync.enabled || brightness == _sent) return;
    _sent = brightness;
    unawaited(_send(brightness));
  }

  Future<void> _send(Brightness brightness) async {
    try {
      await windowManager.setBrightness(brightness);
    } on MissingPluginException {
      // No window plugin (tests, other embedders): nothing to update.
    } on PlatformException {
      // Some platforms don't support it; the title bar keeps its default.
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
