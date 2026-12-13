import 'package:flutter/foundation.dart';

/// Picture adjustments from the Modify colors page (docs/04 — Brightness,
/// Contrast, Saturation, Hue). Values are in the page's own units.
@immutable
class VideoColors {
  const VideoColors({
    this.brightness = defaultBrightness,
    this.contrast = defaultContrast,
    this.saturation = defaultSaturation,
    this.hue = defaultHue,
  });

  /// −100…100, neutral 0.
  final int brightness;

  /// 0–200%, neutral 100.
  final int contrast;

  /// 0–200%, neutral 100.
  final int saturation;

  /// −180…180°, neutral 0.
  final int hue;

  static const defaultBrightness = 0;
  static const defaultContrast = 100;
  static const defaultSaturation = 100;
  static const defaultHue = 0;

  static const minBrightness = -100;
  static const maxBrightness = 100;
  static const minContrast = 0;
  static const maxContrast = 200;
  static const minSaturation = 0;
  static const maxSaturation = 200;
  static const minHue = -180;
  static const maxHue = 180;

  /// True when every value is at its neutral default.
  bool get isDefault => this == const VideoColors();

  /// A copy with the given values, each clamped to its range.
  VideoColors copyWith({
    int? brightness,
    int? contrast,
    int? saturation,
    int? hue,
  }) => VideoColors(
    brightness: (brightness ?? this.brightness).clamp(
      minBrightness,
      maxBrightness,
    ),
    contrast: (contrast ?? this.contrast).clamp(minContrast, maxContrast),
    saturation: (saturation ?? this.saturation).clamp(
      minSaturation,
      maxSaturation,
    ),
    hue: (hue ?? this.hue).clamp(minHue, maxHue),
  );

  @override
  bool operator ==(Object other) =>
      other is VideoColors &&
      other.brightness == brightness &&
      other.contrast == contrast &&
      other.saturation == saturation &&
      other.hue == hue;

  @override
  int get hashCode => Object.hash(brightness, contrast, saturation, hue);

  @override
  String toString() =>
      'VideoColors(brightness: $brightness, contrast: $contrast, '
      'saturation: $saturation, hue: $hue)';
}

/// How the colors reach mpv (docs/04 — Cross-platform colors decision).
enum ColorBackend {
  /// Native mpv `brightness`/`contrast`/`saturation`/`hue` properties.
  /// Windows: they work under H/W rendering, and the bundled libmpv has no
  /// `eq` or `hue` filter.
  native,

  /// `vf=lavfi=[eq=…,hue=h=…]`. Linux: the native properties are a no-op
  /// under S/W rendering.
  filter,
}

/// Label of the color filter in mpv's `vf` chain, for `vf-command`.
const colorFilterLabel = 'lumecolors';

/// The mpv `vf` value for [colors] (Linux). Empty when every value is at
/// its default, so no filter runs (docs/04 — Zero-overhead default).
///
/// `eq` takes brightness −1…1 (neutral 0) and contrast and saturation as
/// factors (neutral 1); `eq` has no hue, so `hue=h=<degrees>` is chained.
/// All four are always present so [colorFilterCommands] can change any of
/// them in place.
String colorFilter(VideoColors colors) {
  if (colors.isDefault) return '';
  final (b, c, s, h) = _filterValues(colors);
  return '@$colorFilterLabel:lavfi=[eq=brightness=$b:contrast=$c:'
      'saturation=$s,hue=h=$h]';
}

/// `vf-command`s that move a running [colorFilter] from [from] to [to]
/// without rebuilding the filter chain, which would stall the picture for
/// a moment on every slider step.
List<List<String>> colorFilterCommands(VideoColors from, VideoColors to) {
  final (b0, c0, s0, h0) = _filterValues(from);
  final (b, c, s, h) = _filterValues(to);
  List<String> cmd(String name, String value, String target) => [
    'vf-command',
    colorFilterLabel,
    name,
    value,
    target,
  ];
  return [
    if (b != b0) cmd('brightness', b, 'eq'),
    if (c != c0) cmd('contrast', c, 'eq'),
    if (s != s0) cmd('saturation', s, 'eq'),
    if (h != h0) cmd('h', h, 'hue'),
  ];
}

(String, String, String, String) _filterValues(VideoColors colors) => (
  _number(colors.brightness / 100),
  _number(colors.contrast / 100),
  _number(colors.saturation / 100),
  '${colors.hue}',
);

/// The native mpv color properties for [colors] (Windows). mpv's neutral is
/// 0 for all four: brightness and hue map directly, contrast and saturation
/// are the percentage − 100.
Map<String, String> nativeColorProperties(VideoColors colors) => {
  'brightness': '${colors.brightness}',
  'contrast': '${colors.contrast - 100}',
  'saturation': '${colors.saturation - 100}',
  'hue': '${colors.hue}',
};

/// `0.5`, `-1`, `1.25`: no trailing zeros, no exponent.
String _number(double value) {
  final text = value.toStringAsFixed(2);
  return text.contains('.')
      ? text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
      : text;
}
