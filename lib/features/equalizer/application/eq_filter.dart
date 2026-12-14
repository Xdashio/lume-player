/// Pure equalizer filter-string builder (docs/04 — Equalizer).
///
/// Builds the mpv `af` option string for 10 bands plus preamp, and defines
/// the built-in presets. Contains no UI, no persistence, no mpv calls.

/// The 10 EQ band frequencies in Hz (docs/04 — Equalizer).
const List<double> eqBandFrequencies = [
  31,
  62,
  125,
  250,
  500,
  1000,
  2000,
  4000,
  8000,
  16000,
];

/// Human-readable labels for the 10 bands (docs/04 — Equalizer).
const List<String> eqBandLabels = [
  '31',
  '62',
  '125',
  '250',
  '500',
  '1k',
  '2k',
  '4k',
  '8k',
  '16k',
];

/// Number of bands.
const int eqBandCount = 10;

/// Minimum and maximum band gain, in dB.
const double eqBandMin = -12;
const double eqBandMax = 12;

/// Minimum and maximum preamp gain, in dB.
const double eqPreampMin = -12;
const double eqPreampMax = 12;

/// Clamp [value] to the band range [-12, 12] dB.
double clampBand(double value) => value.clamp(eqBandMin, eqBandMax);

/// Clamp [value] to the preamp range [-12, 12] dB.
double clampPreamp(double value) => value.clamp(eqPreampMin, eqPreampMax);

/// A named EQ preset with its band gains (dB) and preamp (dB).
class EqPreset {
  /// Creates a preset with [name], [bands] (10 gains in dB) and [preamp].
  const EqPreset(this.name, this.bands, this.preamp);

  /// Display name shown in the preset dropdown.
  final String name;

  /// Gain per band, in dB, in [eqBandFrequencies] order.
  final List<double> bands;

  /// Preamp gain, in dB.
  final double preamp;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EqPreset &&
          runtimeType == other.runtimeType &&
          name == other.name &&
          preamp == other.preamp &&
          _bandsEqual(bands, other.bands);

  @override
  int get hashCode => Object.hash(name, preamp, Object.hashAll(bands));

  static bool _bandsEqual(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// All built-in presets (docs/04 — Equalizer).
List<EqPreset> eqPresets() => [
  EqPreset('Flat', [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], 0),
  EqPreset('Bass Boost', [6, 6, 4, 2, 0, 0, 0, 0, 0, 0], 0),
  EqPreset('Treble Boost', [0, 0, 0, 0, 0, 0, 2, 4, 6, 6], 0),
  EqPreset('Vocal', [0, 0, 2, 4, 6, 4, 2, 0, 0, 0], 0),
  EqPreset('Rock', [6, 4, 2, 0, 0, 0, 2, 4, 6, 0], 2),
  EqPreset('Pop', [2, 2, 2, 2, 2, 2, 2, 2, 2, 2], 1),
  EqPreset('Jazz', [4, 2, 0, 0, 0, 0, 0, 2, 4, 0], 0),
  EqPreset('Classical', [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], -2),
  EqPreset('Electronic', [8, 6, 4, 2, 0, 0, 0, 0, 2, 4], 3),
  EqPreset('Loudness', [6, 4, 2, 0, 0, 0, 0, 0, 0, 0], 4),
];

/// The preset named [name], or `Flat` when unknown.
EqPreset eqPresetByName(String name) {
  try {
    return eqPresets().firstWhere((p) => p.name == name);
  } on StateError {
    return eqPresets().first;
  }
}

/// True when every band and the preamp are at neutral (docs/04: flat =
/// no filter).
bool eqIsFlat(List<double> bands, double preamp) =>
    bands.length == eqBandCount && bands.every((g) => g == 0) && preamp == 0;

/// Formats a gain for mpv and for display: `6`, `-4`, `2.5` — no trailing
/// zeros.
String formatGain(double value) {
  var s = value.toStringAsFixed(2);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    if (s.endsWith('.')) {
      s = s.substring(0, s.length - 1);
    }
  }
  return s;
}

/// A gain with its sign, e.g. `+6`, `-4`, `0`.
String formatDb(double value) {
  final sign = value > 0 ? '+' : '';
  return '${sign}${formatGain(value)}';
}

/// Builds the mpv `af` filter string for [bands] and [preamp], or `''`
/// when flat (no filter needed).
///
/// When [includePreamp] is false the `volume=<preamp>dB` stage is omitted
/// (Windows bundled libmpv has no lavfi `volume` filter; docs/04).
String buildEqFilter({
  required List<double> bands,
  required double preamp,
  bool includePreamp = true,
}) {
  if (eqIsFlat(bands, preamp)) return '';

  final bandsPart = bands
      .asMap()
      .entries
      .map((e) {
        final f = eqBandFrequencies[e.key];
        final freq = f == f.roundToDouble()
            ? f.roundToDouble().toStringAsFixed(0)
            : f.toString();
        return 'equalizer=f=$freq:t=o:w=1:g=${formatGain(e.value)}';
      })
      .join(',');

  final preampPart = includePreamp ? 'volume=${formatGain(preamp)}dB,' : '';
  return 'lavfi=[${preampPart}${bandsPart}]';
}
