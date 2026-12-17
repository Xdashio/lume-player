import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Vertical slider for one equalizer band (docs/04 — Equalizer).
///
/// [value] runs 0.0 (bottom, minimum dB) to 1.0 (top, maximum dB); the
/// parent maps it to its own dB range. Click or drag sets the value; arrow
/// keys nudge it when focused.
class EqSlider extends StatefulWidget {
  const EqSlider({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.semanticValue,
    super.key,
  });

  final double value;
  final ValueChanged<double> onChanged;
  final String semanticLabel;

  /// Read out by screen readers, e.g. "+6 dB".
  final String? semanticValue;

  @override
  State<EqSlider> createState() => _EqSliderState();
}

class _EqSliderState extends State<EqSlider> {
  bool _focused = false;

  double get _value => widget.value.clamp(0.0, 1.0);

  /// Maps a pointer y to 0–1 over the knob's travel; top is 1.0.
  void _setFromDy(double dy, double height) {
    const inset = LumeSizes.sliderKnob / 2;
    final travel = height - 2 * inset;
    if (travel <= 0) return;
    widget.onChanged(1.0 - ((dy - inset) / travel).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      slider: true,
      label: widget.semanticLabel,
      value: widget.semanticValue,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowFocusHighlight: (value) => setState(() => _focused = value),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = constraints.maxHeight;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (d) => _setFromDy(d.localPosition.dy, height),
              onVerticalDragStart: (d) =>
                  _setFromDy(d.localPosition.dy, height),
              onVerticalDragUpdate: (d) =>
                  _setFromDy(d.localPosition.dy, height),
              child: SizedBox(
                width: LumeSizes.minHit,
                height: height,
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
    final centerX = size.width / 2;
    const top = knobRadius;
    final bottom = size.height - knobRadius;
    final usable = (bottom - top).clamp(0.0, double.infinity);
    // value 1.0 → top, 0.0 → bottom.
    final knobY = bottom - usable * value;

    final track = RRect.fromLTRBR(
      centerX - LumeSizes.sliderTrack / 2,
      top,
      centerX + LumeSizes.sliderTrack / 2,
      bottom,
      const Radius.circular(LumeRadius.pill),
    );
    canvas.drawRRect(track, Paint()..color = colors.progressTrack);

    // Filled portion from the top of the track up to the knob.
    final fill = RRect.fromLTRBR(
      centerX - LumeSizes.sliderTrack / 2,
      top,
      centerX + LumeSizes.sliderTrack / 2,
      knobY,
      const Radius.circular(LumeRadius.pill),
    );
    canvas
      ..drawRRect(fill, Paint()..color = colors.accent)
      ..drawCircle(
        Offset(centerX, knobY),
        knobRadius,
        Paint()..color = colors.knob,
      )
      ..drawCircle(
        Offset(centerX, knobY),
        knobRadius - LumeSizes.sliderKnobRing / 2,
        Paint()
          ..color = colors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = LumeSizes.sliderKnobRing,
      );

    if (focused) {
      canvas.drawCircle(
        Offset(centerX, knobY),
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
