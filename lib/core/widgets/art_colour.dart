import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/services/art_palette.dart';
import 'package:lume/services/library_service.dart';
import 'package:material_ui/material_ui.dart';

/// A band of cover colour behind the top of an album or artist page
/// (D-14), fading to the plain surface by [LumeArtColour.bandHeight].
/// Pages without a cover keep the plain surface.
class ArtBand extends ConsumerWidget {
  const ArtBand({required this.artHash, super.key});

  final String? artHash;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = _palette(ref, artHash);
    if (palette == null) return const SizedBox.shrink();
    final lume = context.lume;
    final strength = lume.isDark
        ? LumeArtColour.bandDark
        : LumeArtColour.bandLight;
    return IgnorePointer(
      child: SizedBox(
        key: const Key('art-band'),
        height: LumeArtColour.bandHeight,
        width: double.infinity,
        child: _Picture(spec: ArtPicture.band(lume.surface, palette, strength)),
      ),
    );
  }
}

/// The Now Playing background (D-14): the cover's colourful tone from the
/// top left and its main tone from the bottom right, over the surface.
/// Songs without a cover keep the plain surface.
class ArtWash extends ConsumerWidget {
  const ArtWash({required this.artHash, super.key});

  final String? artHash;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = _palette(ref, artHash);
    if (palette == null) return const SizedBox.shrink();
    final lume = context.lume;
    final strength = lume.isDark
        ? LumeArtColour.washDark
        : LumeArtColour.washLight;
    return IgnorePointer(
      child: SizedBox.expand(
        key: const Key('art-wash'),
        child: Stack(
          fit: StackFit.expand,
          children: [
            _Picture(spec: ArtPicture.wash(lume.surface, palette, strength)),
            const _Grain(),
          ],
        ),
      ),
    );
  }
}

/// A [LumeArtColour.grainTile] square tile of fine grey grain at
/// [LumeArtColour.grainAlpha], as premultiplied RGBA bytes (the form the
/// engine reads them in). The same every time.
@visibleForTesting
Uint8List grainPixels() {
  const size = LumeArtColour.grainTile;
  const alpha = LumeArtColour.grainAlpha;
  final random = math.Random(16);
  final bytes = Uint8List(size * size * 4);
  for (var i = 0; i < bytes.length; i += 4) {
    final grey = (random.nextInt(256) * alpha / 255).round();
    bytes[i] = grey;
    bytes[i + 1] = grey;
    bytes[i + 2] = grey;
    bytes[i + 3] = alpha;
  }
  return bytes;
}

/// Grain over the wash (D-16). A soft fall of colour across a whole window
/// shows steps on an 8-bit screen; a faint, even noise breaks them up.
class _Grain extends StatefulWidget {
  const _Grain();

  @override
  State<_Grain> createState() => _GrainState();
}

class _GrainState extends State<_Grain> {
  ui.Image? _tile;

  @override
  void initState() {
    super.initState();
    ui.decodeImageFromPixels(
      grainPixels(),
      LumeArtColour.grainTile,
      LumeArtColour.grainTile,
      ui.PixelFormat.rgba8888,
      (image) {
        if (!mounted) {
          image.dispose();
          return;
        }
        setState(() => _tile = image);
      },
    );
  }

  @override
  void dispose() {
    _tile?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tile = _tile;
    if (tile == null) return const SizedBox.expand();
    return RawImage(
      key: const Key('art-grain'),
      image: tile,
      fit: BoxFit.none,
      alignment: Alignment.topLeft,
      repeat: ImageRepeat.repeat,
    );
  }
}

ArtPalette? _palette(WidgetRef ref, String? hash) =>
    hash == null ? null : ref.watch(artPaletteProvider(hash)).value;

/// Smooth fall from 1 at [x] = 0 to 0 at [x] = 1.
double _ease(double x) {
  final t = 1 - x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// A small picture of a band or wash, worked out pixel by pixel and
/// stretched smoothly over its box.
///
/// The colours are computed here, already laid over the surface, rather
/// than drawn with a gradient shader: some software GL drivers cut a
/// tall, faint gradient off part way down.
@immutable
@visibleForTesting
class ArtPicture {
  const ArtPicture._(this.width, this.height, this.colourAt, this._key);

  /// The page band: [surface] at the very top, so it meets the toolbar
  /// without a line, rising to [palette]'s wash at [strength] over
  /// [LumeArtColour.bandRise], then easing out to [surface] at the bottom.
  factory ArtPicture.band(Color surface, ArtPalette palette, double strength) =>
      ArtPicture._(1, 64, (x, y) {
        final rise = 1 - _ease(y / LumeArtColour.bandRise);
        return Color.lerp(surface, palette.wash, strength * rise * _ease(y))!;
      }, ('band', surface, palette, strength));

  /// The Now Playing wash: [palette]'s glow from the top left and its
  /// wash from the bottom right, over [surface].
  factory ArtPicture.wash(
    Color surface,
    ArtPalette palette,
    double strength,
  ) => ArtPicture._(48, 48, (x, y) {
    final fromGlow = math.sqrt(math.pow(x - 0.1, 2) + math.pow(y - 0.05, 2));
    final fromWash = math.sqrt(math.pow(x - 0.95, 2) + math.pow(y - 1, 2));
    final under = Color.lerp(
      surface,
      palette.wash,
      strength * 0.8 * _ease(fromWash / 0.9),
    )!;
    return Color.lerp(under, palette.glow, strength * _ease(fromGlow / 0.95))!;
  }, ('wash', surface, palette, strength));

  final int width;
  final int height;

  /// The colour at (x, y), each from 0 to 1 across the picture.
  final Color Function(double x, double y) colourAt;

  final Object _key;

  /// The picture as opaque RGBA bytes, row by row.
  Uint8List pixels() {
    final bytes = Uint8List(width * height * 4);
    var i = 0;
    for (var row = 0; row < height; row++) {
      final y = height == 1 ? 0.0 : row / (height - 1);
      for (var col = 0; col < width; col++) {
        final x = width == 1 ? 0.0 : col / (width - 1);
        final c = colourAt(x, y);
        bytes[i++] = (c.r * 255).round();
        bytes[i++] = (c.g * 255).round();
        bytes[i++] = (c.b * 255).round();
        bytes[i++] = 0xFF;
      }
    }
    return bytes;
  }

  @override
  bool operator ==(Object other) => other is ArtPicture && other._key == _key;

  @override
  int get hashCode => _key.hashCode;
}

/// Shows an [ArtPicture], fading over [LumeArtColour.fade] when it
/// changes.
class _Picture extends StatefulWidget {
  const _Picture({required this.spec});

  final ArtPicture spec;

  @override
  State<_Picture> createState() => _PictureState();
}

class _PictureState extends State<_Picture> {
  ui.Image? _image;
  ui.Image? _previous;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _make();
  }

  @override
  void didUpdateWidget(_Picture old) {
    super.didUpdateWidget(old);
    if (old.spec != widget.spec) _make();
  }

  void _make() {
    final generation = ++_generation;
    final spec = widget.spec;
    ui.decodeImageFromPixels(
      spec.pixels(),
      spec.width,
      spec.height,
      ui.PixelFormat.rgba8888,
      (image) {
        if (!mounted || generation != _generation) {
          image.dispose();
          return;
        }
        setState(() {
          _previous?.dispose();
          _previous = _image;
          _image = image;
        });
      },
    );
  }

  @override
  void dispose() {
    _image?.dispose();
    _previous?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return const SizedBox.expand();
    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : LumeArtColour.fade;
    final previous = _previous;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (previous != null) _raw(previous),
        TweenAnimationBuilder<double>(
          key: ValueKey(image),
          tween: Tween(begin: previous == null ? 1 : 0, end: 1),
          duration: fade,
          builder: (context, t, child) => Opacity(opacity: t, child: child),
          child: _raw(image),
        ),
      ],
    );
  }

  Widget _raw(ui.Image image) => RawImage(
    image: image,
    fit: BoxFit.fill,
    filterQuality: FilterQuality.high,
  );
}
