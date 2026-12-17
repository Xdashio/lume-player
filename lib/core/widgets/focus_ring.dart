import 'package:flutter/services.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Draws the keyboard focus ring around [child] (docs/06 — Accessibility):
/// a 2px `accent` line just outside the element, shown while anything
/// inside [child] has focus and the user is moving focus with the keyboard.
///
/// It takes no focus itself, so it can wrap an `InkWell`, a button or a
/// whole row that owns its own focus node.
class FocusRing extends StatefulWidget {
  /// Wraps [child]; the ring follows [borderRadius] (or a circle).
  const FocusRing({
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.circle = false,
    super.key,
  });

  /// The focusable element.
  final Widget child;

  /// Corner radius of the element; the ring grows it by its own width.
  final BorderRadius borderRadius;

  /// Draws a round ring, for round buttons.
  final bool circle;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  bool _focused = false;
  bool _keyboard = _usingKeyboard;

  static bool get _usingKeyboard =>
      FocusManager.instance.highlightMode == FocusHighlightMode.traditional;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_onMode);
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_onMode);
    super.dispose();
  }

  void _onMode(FocusHighlightMode mode) {
    final keyboard = mode == FocusHighlightMode.traditional;
    if (keyboard != _keyboard) setState(() => _keyboard = keyboard);
  }

  @override
  Widget build(BuildContext context) {
    const width = LumeSizes.focusRing;
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      includeSemantics: false,
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.passthrough,
        children: [
          widget.child,
          if (_focused && _keyboard)
            Positioned(
              left: -width,
              top: -width,
              right: -width,
              bottom: -width,
              child: IgnorePointer(
                child: DecoratedBox(
                  key: const ValueKey('focus-ring'),
                  decoration: BoxDecoration(
                    shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
                    borderRadius: widget.circle
                        ? null
                        : widget.borderRadius +
                              const BorderRadius.all(Radius.circular(width)),
                    border: Border.all(
                      color: context.lume.accent,
                      width: width,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Makes a mouse-only row a keyboard stop (docs/08): it takes focus with
/// Tab, shows the [FocusRing], and Enter runs [onActivate] — the same thing
/// a click does. Space is left alone, so it keeps playing and pausing.
class FocusTapTarget extends StatelessWidget {
  /// Wraps [child]; Enter calls [onActivate].
  const FocusTapTarget({
    required this.child,
    required this.onActivate,
    this.borderRadius = const BorderRadius.all(Radius.circular(LumeRadius.sm)),
    super.key,
  });

  /// The row.
  final Widget child;

  /// What Enter does; null leaves the row out of keyboard focus.
  final VoidCallback? onActivate;

  /// Corner radius of the ring.
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) => FocusRing(
    borderRadius: borderRadius,
    child: FocusableActionDetector(
      enabled: onActivate != null,
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): _EnterIntent(),
        SingleActivator(LogicalKeyboardKey.numpadEnter): _EnterIntent(),
      },
      actions: {
        _EnterIntent: CallbackAction<_EnterIntent>(
          onInvoke: (_) {
            onActivate?.call();
            return null;
          },
        ),
      },
      child: child,
    ),
  );
}

/// Enter on a focused row. Its own intent, not [ActivateIntent], so Space
/// (which the app maps to activate) keeps its play/pause meaning.
class _EnterIntent extends Intent {
  const _EnterIntent();
}
