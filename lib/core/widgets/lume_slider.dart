import 'package:flutter/services.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Horizontal slider from docs/06 — Slider.
///
/// Track 4px `progressTrack`, fill `accent`, 14px white knob with a 2px
/// `accent` ring. [value] runs 0.0–1.0; the parent maps it to its own range.
/// Click or drag sets the value; arrow keys move it by [step] when focused.
class LumeSlider extends StatefulWidget {
  const LumeSlider({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.semanticValue,
    this.step = 0.05,
    super.key,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final String semanticLabel;

  /// Read out by screen readers, e.g. "40%". Defaults to the percentage.
  final String? semanticValue;
  final double step;

  @override
  State<LumeSlider> createState() => _LumeSliderState();
}

class _LumeSliderState extends State<LumeSlider> {
  bool _focused = false;

  double get _value => widget.value.clamp(0.0, 1.0);

  /// Maps a pointer x to 0–1 over the knob's travel, so the knob lands
  /// under the pointer.
  void _setFromDx(double dx, double width) {
    const inset = LumeSizes.sliderKnob / 2;
    final travel = width - 2 * inset;
    if (travel <= 0) return;
    widget.onChanged(((dx - inset) / travel).clamp(0.0, 1.0));
  }

  void _nudge(double delta) =>
      widget.onChanged((_value + delta).clamp(0.0, 1.0));

  @override
  Widget build(BuildContext context) {
    String percent(double v) => '${(v.clamp(0.0, 1.0) * 100).round()}%';
    return Semantics(
      slider: true,
      label: widget.semanticLabel,
      value: widget.semanticValue ?? percent(_value),
      increasedValue: percent(_value + widget.step),
      decreasedValue: percent(_value - widget.step),
      onIncrease: () => _nudge(widget.step),
      onDecrease: () => _nudge(-widget.step),
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.arrowRight): _NudgeIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowUp): _NudgeIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _NudgeIntent(-1),
          SingleActivator(LogicalKeyboardKey.arrowDown): _NudgeIntent(-1),
        },
        actions: <Type, Action<Intent>>{
          _NudgeIntent: CallbackAction<_NudgeIntent>(
            onInvoke: (intent) {
              _nudge(widget.step * intent.direction);
              return null;
            },
          ),
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _setFromDx(d.localPosition.dx, width),
              onHorizontalDragStart: (d) =>
                  _setFromDx(d.localPosition.dx, width),
              onHorizontalDragUpdate: (d) =>
                  _setFromDx(d.localPosition.dx, width),
              child: SizedBox(
                height: LumeSizes.minHit,
                width: width,
                child: CustomPaint(
                  painter: _SliderPainter(
                    value: _value,
                    focused: _focused,
                    colors: context.lume,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NudgeIntent extends Intent {
  const _NudgeIntent(this.direction);

  final int direction;
}

class _SliderPainter extends CustomPainter {
  _SliderPainter({
    required this.value,
    required this.focused,
    required this.colors,
  });

  final double value;
  final LumePalette colors;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    const knobRadius = LumeSizes.sliderKnob / 2;
    final centerY = size.height / 2;
    const left = knobRadius;
    final right = size.width - knobRadius;
    final usable = (right - left).clamp(0.0, double.infinity);
    final knobX = left + usable * value;

    final track = RRect.fromLTRBR(
      left,
      centerY - LumeSizes.sliderTrack / 2,
      right,
      centerY + LumeSizes.sliderTrack / 2,
      const Radius.circular(LumeRadius.pill),
    );
    canvas.drawRRect(track, Paint()..color = colors.progressTrack);

    final fill = RRect.fromLTRBR(
      left,
      centerY - LumeSizes.sliderTrack / 2,
      knobX,
      centerY + LumeSizes.sliderTrack / 2,
      const Radius.circular(LumeRadius.pill),
    );
    canvas
      ..drawRRect(fill, Paint()..color = colors.accent)
      ..drawCircle(
        Offset(knobX, centerY),
        knobRadius,
        Paint()..color = colors.knob,
      )
      ..drawCircle(
        Offset(knobX, centerY),
        knobRadius - LumeSizes.sliderKnobRing / 2,
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = LumeSizes.sliderKnobRing,
      );

    if (focused) {
      canvas.drawCircle(
        Offset(knobX, centerY),
        knobRadius + LumeSizes.focusRing,
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = LumeSizes.focusRing,
      );
    }
  }

  @override
  bool shouldRepaint(_SliderPainter old) =>
      old.value != value || old.focused != focused || old.colors != colors;
}
