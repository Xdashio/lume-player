import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// Idle time before the player chrome and cursor hide (docs/06 — Principles).
const autoHideDelay = Duration(milliseconds: 2500);

/// Hides the player chrome and the mouse cursor after [delay] without
/// pointer activity, but only while [active] (i.e. while playing).
///
/// Any mouse move, enter or press shows the chrome again and restarts the
/// timer. When [active] turns false the chrome shows and stays.
/// [builder] gets whether the chrome is visible.
class AutoHide extends StatefulWidget {
  const AutoHide({
    required this.active,
    required this.builder,
    this.delay = autoHideDelay,
    super.key,
  });

  final bool active;
  final Duration delay;
  final Widget Function(BuildContext context, bool visible) builder;

  @override
  State<AutoHide> createState() => _AutoHideState();
}

class _AutoHideState extends State<AutoHide> {
  Timer? _timer;
  bool _visible = true;

  @override
  void initState() {
    super.initState();
    if (widget.active) _restart();
  }

  @override
  void didUpdateWidget(AutoHide oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active == oldWidget.active) return;
    if (widget.active) {
      _restart();
    } else {
      _timer?.cancel();
      _show();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _restart() {
    _timer?.cancel();
    _timer = Timer(widget.delay, _hide);
  }

  void _hide() {
    if (mounted && _visible) setState(() => _visible = false);
  }

  void _show() {
    if (!_visible) setState(() => _visible = true);
  }

  void _onActivity() {
    _show();
    if (widget.active) _restart();
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: _visible ? MouseCursor.defer : SystemMouseCursors.none,
      onEnter: (_) => _onActivity(),
      onHover: (_) => _onActivity(),
      child: Listener(
        onPointerDown: (_) => _onActivity(),
        onPointerMove: (_) => _onActivity(),
        onPointerSignal: (_) => _onActivity(),
        child: widget.builder(context, _visible),
      ),
    );
  }
}
