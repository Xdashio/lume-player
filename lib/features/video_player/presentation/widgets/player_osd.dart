import 'dart:async';

import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Feeds [PlayerOsd]: each [show] puts a note up and restarts its time.
class OsdController extends ChangeNotifier {
  String? _message;
  int _serial = 0;

  /// The note to show, or null.
  String? get message => _message;

  /// Bumps on every [show], so the same text shown twice restarts the timer.
  int get serial => _serial;

  void show(String message) {
    _message = message;
    _serial++;
    notifyListeners();
  }
}

/// Short note in the top-left corner that confirms a key press:
/// "Volume 80%", "Speed 1.5x", "Forward 10s" (docs/08). Gone after
/// [LumeMotion.osd].
class PlayerOsd extends StatefulWidget {
  const PlayerOsd({required this.controller, super.key});

  final OsdController controller;

  @override
  State<PlayerOsd> createState() => _PlayerOsdState();
}

class _PlayerOsdState extends State<PlayerOsd> {
  Timer? _timer;
  String? _text;
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onShow);
  }

  @override
  void didUpdateWidget(PlayerOsd oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onShow);
      widget.controller.addListener(_onShow);
    }
  }

  void _onShow() {
    _timer?.cancel();
    setState(() {
      _text = widget.controller.message;
      _visible = _text != null;
    });
    _timer = Timer(LumeMotion.osd, () {
      if (mounted) setState(() => _visible = false);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.controller.removeListener(_onShow);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = _text;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.only(
            left: LumeSpacing.lg,
            top: LumeSizes.osdTop,
          ),
          child: AnimatedOpacity(
            opacity: _visible ? 1 : 0,
            duration: LumeMotion.durationOf(context, LumeMotion.fast),
            curve: LumeMotion.fastCurve,
            child: text == null
                ? const SizedBox.shrink()
                : DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.lume.panel,
                      borderRadius: BorderRadius.circular(LumeRadius.sm),
                      border: Border.all(color: context.lume.panelBorder),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LumeSpacing.md,
                        vertical: LumeSpacing.sm,
                      ),
                      child: Text(
                        text,
                        style: LumeType.bodyStrong.copyWith(
                          color: context.lume.textPrimary,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
