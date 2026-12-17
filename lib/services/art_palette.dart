import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' show Color;

import 'package:image/image.dart' as img;
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// The two colours Lume takes from an album cover (D-14).
///
/// Only art-driven surfaces use them: the band behind an album or artist
/// header and the Now Playing background. Chrome stays neutral and amber
/// stays the one accent (D-02).
@immutable
class ArtPalette {
  const ArtPalette({required this.base, required this.vivid});

  /// The colour that covers most of the cover.
  final Color base;

  /// The most colourful colour the cover has much of; [base] when the
  /// cover is grey.
  final Color vivid;

  /// [base] eased into a range that reads as a wash under text: not near
  /// black or white, and not loud. When [base] is a grey (a black or white
  /// cover with colour on it), [vivid] stands in, so the wash carries the
  /// cover's colour. Grey covers stay grey.
  Color get wash {
    final grey = _Hsl.of(base).s < _greyBelow;
    final colourful = _Hsl.of(vivid).s >= _colourfulFrom;
    return _ease(grey && colourful ? vivid : base);
  }

  /// [vivid] eased the same way.
  Color get glow => _ease(vivid);

  @override
  bool operator ==(Object other) =>
      other is ArtPalette && other.base == base && other.vivid == vivid;

  @override
  int get hashCode => Object.hash(base, vivid);

  @override
  String toString() => '${_hex(base)} ${_hex(vivid)}';

  /// Reads `#rrggbb #rrggbb`, as [toString] writes it; null when it isn't.
  static ArtPalette? parse(String text) {
    final parts = text.trim().split(RegExp(r'\s+'));
    if (parts.length != 2) return null;
    final base = _parseHex(parts[0]);
    final vivid = _parseHex(parts[1]);
    if (base == null || vivid == null) return null;
    return ArtPalette(base: base, vivid: vivid);
  }
}

/// Side length the cover is shrunk to before counting its colours.
const _sample = 48;

/// Bits kept per channel when grouping similar colours.
const _bits = 4;

/// Finds the [ArtPalette] of [image].
///
/// Pixels are grouped by colour at [_bits] bits per channel. The biggest
/// group gives [ArtPalette.base]; the group with the best mix of size and
/// saturation, ignoring near black and near white, gives
/// [ArtPalette.vivid]. Each colour is its group's average, so it is one
/// the cover really has.
ArtPalette paletteOf(img.Image image) {
  final small = img.copyResize(
    image,
    width: _sample,
    height: _sample,
    interpolation: img.Interpolation.average,
  );
  final groups = <int, _Group>{};
  const shift = 8 - _bits;
  for (final pixel in small) {
    final r = pixel.r.toInt();
    final g = pixel.g.toInt();
    final b = pixel.b.toInt();
    final key =
        (r >> shift) << (2 * _bits) | (g >> shift) << _bits | b >> shift;
    groups.putIfAbsent(key, _Group.new).add(r, g, b);
  }
  final all = groups.values.toList();
  final base = all.reduce((a, b) => b.count > a.count ? b : a);
  _Group? vivid;
  var best = 0.0;
  for (final group in all) {
    final hsl = _Hsl.of(group.colour);
    if (hsl.l < 0.15 || hsl.l > 0.9) continue;
    final score = group.count * hsl.s * hsl.s;
    if (score > best) {
      best = score;
      vivid = group;
    }
  }
  // A few colourful pixels on a grey cover are noise, not its colour.
  final vividColour = vivid == null || vivid.count < small.length * 0.02
      ? base.colour
      : vivid.colour;
  return ArtPalette(base: base.colour, vivid: vividColour);
}

/// The palette file next to cover [hash] in [artDir].
File paletteFile(String artDir, String hash) =>
    File(p.join(artDir, '$hash.palette'));

/// Writes [palette] next to cover [hash], through a `.part` file so a
/// reader never sees half.
void writePalette(String artDir, String hash, ArtPalette palette) {
  final out = paletteFile(artDir, hash);
  File('${out.path}.part')
    ..writeAsStringSync(palette.toString())
    ..renameSync(out.path);
}

/// The palette of cover [hash] in [artDir]: read from its palette file,
/// or worked out from the cached cover and saved for next time (covers
/// cached before D-14 have none). Null when there is no cover to read.
ArtPalette? loadPalette(String artDir, String hash) {
  final saved = paletteFile(artDir, hash);
  if (saved.existsSync()) {
    try {
      final palette = ArtPalette.parse(saved.readAsStringSync());
      if (palette != null) return palette;
    } on FileSystemException {
      // Unreadable: work it out again below.
    }
  }
  final cover = File(p.join(artDir, '$hash.jpg'));
  if (!cover.existsSync()) return null;
  final img.Image? image;
  try {
    image = img.decodeImage(cover.readAsBytesSync());
  } on Object {
    return null;
  }
  if (image == null) return null;
  final palette = paletteOf(image);
  try {
    writePalette(artDir, hash, palette);
  } on FileSystemException {
    // A read-only cache still gets the colour, just not saved.
  }
  return palette;
}

/// [loadPalette] in a background isolate.
Future<ArtPalette?> loadPaletteInIsolate(String artDir, String hash) =>
    Isolate.run(() => loadPalette(artDir, hash), debugName: 'art-palette');

class _Group {
  int count = 0;
  int _r = 0;
  int _g = 0;
  int _b = 0;

  void add(int r, int g, int b) {
    count++;
    _r += r;
    _g += g;
    _b += b;
  }

  Color get colour => Color.fromARGB(
    0xFF,
    (_r / count).round(),
    (_g / count).round(),
    (_b / count).round(),
  );
}

/// Lightness kept for a wash: dark enough for light text over the dark
/// player, light enough to show over a dark surface.
const _washLightness = (min: 0.32, max: 0.52);

/// Saturation under which a colour reads as grey.
const _greyBelow = 0.15;

/// Saturation from which a colour reads as a colour.
const _colourfulFrom = 0.3;

/// Most saturation kept for a wash.
const _washSaturation = 0.62;

Color _ease(Color colour) {
  final hsl = _Hsl.of(colour);
  return _Hsl(
    hsl.h,
    math.min(hsl.s, _washSaturation),
    hsl.l.clamp(_washLightness.min, _washLightness.max),
  ).toColor();
}

class _Hsl {
  const _Hsl(this.h, this.s, this.l);

  factory _Hsl.of(Color c) {
    final r = c.r;
    final g = c.g;
    final b = c.b;
    final max = math.max(r, math.max(g, b));
    final min = math.min(r, math.min(g, b));
    final l = (max + min) / 2;
    if (max == min) return _Hsl(0, 0, l);
    final d = max - min;
    final s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
    final double h;
    if (max == r) {
      h = ((g - b) / d + (g < b ? 6 : 0)) / 6;
    } else if (max == g) {
      h = ((b - r) / d + 2) / 6;
    } else {
      h = ((r - g) / d + 4) / 6;
    }
    return _Hsl(h, s, l);
  }

  final double h;
  final double s;
  final double l;

  Color toColor() {
    if (s == 0) return Color.from(alpha: 1, red: l, green: l, blue: l);
    final q = l < 0.5 ? l * (1 + s) : l + s - l * s;
    final p = 2 * l - q;
    return Color.from(
      alpha: 1,
      red: _hue(p, q, h + 1 / 3),
      green: _hue(p, q, h),
      blue: _hue(p, q, h - 1 / 3),
    );
  }

  static double _hue(double p, double q, double t) {
    var x = t;
    if (x < 0) x += 1;
    if (x > 1) x -= 1;
    if (x < 1 / 6) return p + (q - p) * 6 * x;
    if (x < 1 / 2) return q;
    if (x < 2 / 3) return p + (q - p) * (2 / 3 - x) * 6;
    return p;
  }
}

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

Color? _parseHex(String text) {
  if (!RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(text)) return null;
  return Color(0xFF000000 | int.parse(text.substring(1), radix: 16));
}
