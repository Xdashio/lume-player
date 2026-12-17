import 'package:lume/core/theme/palette.dart';
import 'package:material_ui/material_ui.dart';

/// The Lume mark (P8-10, docs/06 — Mark): light through a lens. A soft lens
/// on the left and the light leaving it as a play-shaped beam.
///
/// Drawn from the same 100×100 path data as `assets/branding/lume-mark.svg`
/// (see [LumeMarkGeometry]); a test keeps the two in step.
class LumeMark extends StatelessWidget {
  /// The mark on its indigo→periwinkle tile, as in the rail and app icon.
  const LumeMark({this.size = 44, super.key}) : color = null, tiled = true;

  /// The mark alone in [color], for empty states and placeholder art.
  /// [color] defaults to the palette's accent.
  const LumeMark.glyph({this.size = 44, this.color, super.key}) : tiled = false;

  final double size;

  final Color? color;

  /// Draws the mark on its tile rather than as a bare glyph.
  final bool tiled;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: LumeMarkPainter(
        color: tiled ? null : color ?? context.lume.accent,
      ),
    ),
  );
}

/// The mark's shapes in a 100×100 box, written as SVG path data so the
/// branding files can be checked against them.
abstract final class LumeMarkGeometry {
  static const tileRadius = 24.0;
  static const tileTop = Color(0xFF3A3E9C);
  static const tileBottom = Color(0xFF8E94F0);

  /// `M28 20Q40 50 28 80Q16 50 28 20Z`: a lens standing on its edge.
  static const lensPath = 'M28 20Q40 50 28 80Q16 50 28 20Z';

  /// `M42 32L74 50L42 68Z`, drawn with a 6-unit round join: the beam.
  static const beamPath = 'M42 32L74 50L42 68Z';
  static const beamStroke = 6.0;

  /// How much the beam fades toward its tip.
  static const beamTipOpacity = 0.78;
  static const lensOpacityOnTile = 0.3;
  static const lensOpacityGlyph = 0.45;

  static Path lens(double scale) => Path()
    ..moveTo(28 * scale, 20 * scale)
    ..quadraticBezierTo(40 * scale, 50 * scale, 28 * scale, 80 * scale)
    ..quadraticBezierTo(16 * scale, 50 * scale, 28 * scale, 20 * scale)
    ..close();

  static Path beam(double scale) => Path()
    ..moveTo(42 * scale, 32 * scale)
    ..lineTo(74 * scale, 50 * scale)
    ..lineTo(42 * scale, 68 * scale)
    ..close();
}

/// Paints the mark into its square; also used inside placeholder art.
class LumeMarkPainter extends CustomPainter {
  const LumeMarkPainter({this.color});

  /// Null paints the tiled mark in white on the gradient tile.
  final Color? color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 100;
    final ink = color ?? const Color(0xFFFFFFFF);
    if (color == null) {
      final tile = RRect.fromRectAndRadius(
        Offset.zero & Size.square(100 * scale),
        Radius.circular(LumeMarkGeometry.tileRadius * scale),
      );
      canvas.drawRRect(
        tile,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [LumeMarkGeometry.tileTop, LumeMarkGeometry.tileBottom],
          ).createShader(tile.outerRect),
      );
    }
    final lensOpacity = color == null
        ? LumeMarkGeometry.lensOpacityOnTile
        : LumeMarkGeometry.lensOpacityGlyph;
    canvas.drawPath(
      LumeMarkGeometry.lens(scale),
      Paint()
        ..isAntiAlias = true
        ..color = ink.withValues(alpha: ink.a * lensOpacity),
    );
    final beamShader = LinearGradient(
      colors: [
        ink,
        ink.withValues(alpha: ink.a * LumeMarkGeometry.beamTipOpacity),
      ],
    ).createShader(Rect.fromLTRB(42 * scale, 0, 74 * scale, 100 * scale));
    final beam = LumeMarkGeometry.beam(scale);
    canvas
      ..drawPath(beam, Paint()..shader = beamShader)
      ..drawPath(
        beam,
        Paint()
          ..shader = beamShader
          ..style = PaintingStyle.stroke
          ..strokeWidth = LumeMarkGeometry.beamStroke * scale
          ..strokeJoin = StrokeJoin.round,
      );
  }

  @override
  bool shouldRepaint(LumeMarkPainter oldDelegate) => oldDelegate.color != color;
}
