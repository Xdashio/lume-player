import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The Lume mark, Beam (D-12, docs/06 — Mark): a lamp slot throwing a beam of
/// light, with a play notch cut out of the beam. The slot is also the "l" of
/// the wordmark.
///
/// Drawn from the same 100×100 shapes as `assets/branding/lume-mark.svg`
/// (see [LumeMarkGeometry]); a test keeps the two in step.
class LumeMark extends StatelessWidget {
  /// The mark on its dark tile, as in the app icon.
  const LumeMark({this.size = 44, super.key}) : color = null, tiled = true;

  /// The mark alone in [color], for the sidebar, empty states and
  /// placeholder art. [color] defaults to the palette's accent.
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

/// The mark's shapes in a 100×100 box, written as SVG values so the branding
/// files can be checked against them.
abstract final class LumeMarkGeometry {
  static const tileRadius = 22.0;
  static const tileTop = Color(0xFF252320);
  static const tileBottom = Color(0xFF0E0D0C);

  /// Amber of the light on the tile (the dark palette's accent).
  static const tileLight = Color(0xFFF2A541);

  /// The lamp slot: `<rect x="22" y="24" width="14" height="52" rx="7"/>`.
  static const slot = Rect.fromLTWH(22, 24, 14, 52);
  static const slotRadius = 7.0;

  /// `M36 30L86 10L86 90L36 70Z`: the beam, widening as it leaves the slot.
  static const beamPath = 'M36 30L86 10L86 90L36 70Z';

  /// How strong the beam is at the slot; it fades to nothing at its end.
  static const beamOpacity = 0.78;

  /// The play notch cut out of the beam: the triangle 52,40 68,50 52,60
  /// with its corners rounded by 2.
  static const notchPath =
      'M53.06 38.3L69.06 48.3A2 2 0 0 1 69.06 51.7L53.06 61.7A2 2 0 0 1 '
      '50 60L50 40A2 2 0 0 1 53.06 38.3Z';

  static RRect slotRRect(double scale) => RRect.fromRectAndRadius(
    Rect.fromLTWH(
      slot.left * scale,
      slot.top * scale,
      slot.width * scale,
      slot.height * scale,
    ),
    Radius.circular(slotRadius * scale),
  );

  static Path beam(double scale) => Path()
    ..moveTo(36 * scale, 30 * scale)
    ..lineTo(86 * scale, 10 * scale)
    ..lineTo(86 * scale, 90 * scale)
    ..lineTo(36 * scale, 70 * scale)
    ..close();

  static Path notch(double scale) {
    final corner = Radius.circular(2 * scale);
    Offset at(double x, double y) => Offset(x * scale, y * scale);
    return Path()
      ..moveTo(53.06 * scale, 38.3 * scale)
      ..lineTo(69.06 * scale, 48.3 * scale)
      ..arcToPoint(at(69.06, 51.7), radius: corner)
      ..lineTo(53.06 * scale, 61.7 * scale)
      ..arcToPoint(at(50, 60), radius: corner)
      ..lineTo(50 * scale, 40 * scale)
      ..arcToPoint(at(53.06, 38.3), radius: corner)
      ..close();
  }
}

/// Paints the mark into its square; also used inside placeholder art.
class LumeMarkPainter extends CustomPainter {
  const LumeMarkPainter({this.color});

  /// Null paints the mark in amber on its dark tile.
  final Color? color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.shortestSide / 100;
    final box = Offset.zero & Size.square(100 * scale);
    final light = color ?? LumeMarkGeometry.tileLight;
    if (color == null) {
      final tile = RRect.fromRectAndRadius(
        box,
        Radius.circular(LumeMarkGeometry.tileRadius * scale),
      );
      canvas.drawRRect(
        tile,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [LumeMarkGeometry.tileTop, LumeMarkGeometry.tileBottom],
          ).createShader(tile.outerRect),
      );
    }
    // The beam and its notch go in a layer of their own so the notch cuts
    // through to whatever is under the mark.
    canvas
      ..saveLayer(box, Paint())
      ..drawPath(
        LumeMarkGeometry.beam(scale),
        Paint()
          ..shader = LinearGradient(
            colors: [
              light.withValues(alpha: light.a * LumeMarkGeometry.beamOpacity),
              light.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTRB(36 * scale, 0, 86 * scale, 0)),
      )
      ..drawPath(
        LumeMarkGeometry.notch(scale),
        Paint()
          ..isAntiAlias = true
          ..blendMode = BlendMode.dstOut,
      )
      ..restore()
      ..drawRRect(LumeMarkGeometry.slotRRect(scale), Paint()..color = light);
  }

  @override
  bool shouldRepaint(LumeMarkPainter oldDelegate) => oldDelegate.color != color;
}

/// The wordmark: the slot stands in for the "l" and its light falls across
/// "ume". Used at the top of the open sidebar.
class LumeWordmark extends StatelessWidget {
  const LumeWordmark({this.fontSize = 20, super.key});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final lume = context.lume;
    final style = LumeType.title.copyWith(
      color: lume.textPrimary,
      fontSize: fontSize,
      fontWeight: FontWeight.w700,
      height: 1,
      letterSpacing: -fontSize * 0.02,
    );
    final slotWidth = fontSize * 0.2;
    final slotHeight = fontSize * 0.74;
    return Semantics(
      label: 'Lume',
      excludeSemantics: true,
      child: CustomPaint(
        painter: _WordmarkGlow(
          color: lume.accent,
          start: slotWidth,
          slotHeight: slotHeight,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: fontSize * 0.04),
              child: Container(
                key: const Key('wordmark-slot'),
                width: slotWidth,
                height: slotHeight,
                decoration: BoxDecoration(
                  color: lume.accent,
                  borderRadius: BorderRadius.circular(slotWidth / 2),
                ),
              ),
            ),
            SizedBox(width: fontSize * 0.12),
            Text('ume', style: style),
          ],
        ),
      ),
    );
  }
}

/// The soft light from the slot over "ume".
class _WordmarkGlow extends CustomPainter {
  const _WordmarkGlow({
    required this.color,
    required this.start,
    required this.slotHeight,
  });

  final Color color;
  final double start;
  final double slotHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final top = size.height - slotHeight;
    final mid = top + slotHeight * 0.3;
    final end = size.width;
    final path = Path()
      ..moveTo(start, mid - slotHeight * 0.18)
      ..lineTo(end, mid - slotHeight * 0.55)
      ..lineTo(end, mid + slotHeight * 0.55)
      ..lineTo(start, mid + slotHeight * 0.18)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0)],
        ).createShader(Rect.fromLTRB(start, 0, end, 0)),
    );
  }

  @override
  bool shouldRepaint(_WordmarkGlow oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.start != start ||
      oldDelegate.slotHeight != slotHeight;
}
