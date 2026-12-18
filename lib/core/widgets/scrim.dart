import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The colour of a top-to-bottom [gradient] at [t] (0 top, 1 bottom).
@visibleForTesting
Color gradientColourAt(LinearGradient gradient, double t) {
  final colours = gradient.colors;
  final stops =
      gradient.stops ??
      [for (var i = 0; i < colours.length; i++) i / (colours.length - 1)];
  if (t <= stops.first) return colours.first;
  for (var i = 1; i < stops.length; i++) {
    if (t <= stops[i]) {
      final span = stops[i] - stops[i - 1];
      final local = span == 0 ? 1.0 : (t - stops[i - 1]) / span;
      return Color.lerp(colours[i - 1], colours[i], local)!;
    }
  }
  return colours.last;
}

/// A top-to-bottom [gradient] over the video, drawn as a small picture
/// worked out pixel by pixel and stretched over its box (UX-03).
///
/// A gradient shader would do, but some software GL drivers (the ones
/// used on computers without a graphics card) cut a tall, faint gradient
/// off part way down, leaving a hard line across a bright picture.
class LumeScrim extends StatefulWidget {
  const LumeScrim({required this.gradient, super.key});

  /// Top to bottom.
  final LinearGradient gradient;

  /// Rows in the picture; it is stretched smoothly to the box.
  static const rows = 64;

  @override
  State<LumeScrim> createState() => _LumeScrimState();
}

class _LumeScrimState extends State<LumeScrim> {
  ui.Image? _image;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _make();
  }

  @override
  void didUpdateWidget(LumeScrim old) {
    super.didUpdateWidget(old);
    if (old.gradient != widget.gradient) _make();
  }

  void _make() {
    final generation = ++_generation;
    const rows = LumeScrim.rows;
    final bytes = Uint8List(rows * 4);
    for (var row = 0; row < rows; row++) {
      final c = gradientColourAt(widget.gradient, row / (rows - 1));
      bytes
        ..[row * 4] = (c.r * 255).round()
        ..[row * 4 + 1] = (c.g * 255).round()
        ..[row * 4 + 2] = (c.b * 255).round()
        ..[row * 4 + 3] = (c.a * 255).round();
    }
    ui.decodeImageFromPixels(bytes, 1, rows, ui.PixelFormat.rgba8888, (image) {
      if (!mounted || generation != _generation) {
        image.dispose();
        return;
      }
      setState(() {
        _image?.dispose();
        _image = image;
      });
    });
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return const SizedBox.expand();
    return RawImage(
      image: image,
      fit: BoxFit.fill,
      filterQuality: FilterQuality.high,
    );
  }
}
