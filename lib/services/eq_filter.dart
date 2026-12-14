/// The equalizer's mpv `af` filter string and its presets (docs/04 ·
/// Equalizer). Pure: no UI, no persistence, no mpv calls.
library;

/// The 10 EQ band frequencies in Hz (docs/04 · Equalizer).
const List<int> eqBandFrequencies = [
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

/// Labels for the 10 bands, as the dialog shows them.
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

/// Lowest and highest band gain, in dB.
const double eqBandMin = -12;
const double eqBandMax = 12;

/// Lowest and highest preamp gain, in dB.
const double eqPreampMin = -12;
const double eqPreampMax = 12;

/// The preset name shown once a band or the preamp is moved by hand.
const String eqCustomPreset = 'Custom';

/// [value] kept within the band range.
double clampBand(double value) => value.clamp(eqBandMin, eqBandMax);

/// [value] kept within the preamp range.
double clampPreamp(double value) => value.clamp(eqPreampMin, eqPreampMax);

/// A named preset: its band gains and preamp, in dB.
class EqPreset {
  const EqPreset(this.name, this.bands, this.preamp);

  /// Name shown in the preset dropdown.
  final String name;

  /// Gain per band, in [eqBandFrequencies] order.
  final List<double> bands;

  /// Preamp gain. Never above minus the largest boost, so a preset can't
  /// push the signal into clipping.
  final double preamp;
}

/// The built-in presets (docs/04 · Equalizer).
const List<EqPreset> eqPresets = [
  EqPreset('Flat', [0, 0, 0, 0, 0, 0, 0, 0, 0, 0], 0),
  EqPreset('Bass Boost', [6, 6, 4, 2, 0, 0, 0, 0, 0, 0], -6),
  EqPreset('Treble Boost', [0, 0, 0, 0, 0, 0, 2, 4, 6, 6], -6),
  EqPreset('Vocal', [-2, -2, 0, 2, 4, 4, 2, 0, -2, -2], -4),
  EqPreset('Rock', [5, 4, 2, 0, -1, 0, 2, 3, 4, 4], -5),
  EqPreset('Pop', [-1, 0, 2, 3, 4, 3, 2, 0, -1, -1], -4),
  EqPreset('Jazz', [3, 2, 1, 2, -1, -1, 0, 1, 2, 3], -3),
  EqPreset('Classical', [4, 3, 2, 0, 0, 0, -1, 0, 2, 3], -4),
  EqPreset('Electronic', [6, 5, 2, 0, -2, 0, 1, 3, 4, 5], -6),
  EqPreset('Loudness', [6, 4, 0, 0, -2, 0, 0, 2, 4, 5], -6),
];

/// The preset called [name], or null for [eqCustomPreset] and unknown
/// names.
EqPreset? eqPresetByName(String name) {
  for (final preset in eqPresets) {
    if (preset.name == name) return preset;
  }
  return null;
}

/// Whether every band and the preamp are at 0 dB: nothing to filter.
bool eqIsFlat(List<double> bands, double preamp) =>
    bands.length == eqBandCount && bands.every((g) => g == 0) && preamp == 0;

/// A gain as mpv and the dialog write it: `6`, `-4`, `2.5`.
String formatGain(double value) {
  var text = value.toStringAsFixed(2);
  if (text.contains('.')) {
    text = text.replaceFirst(RegExp(r'0+$'), '');
    if (text.endsWith('.')) text = text.substring(0, text.length - 1);
  }
  return text == '-0' ? '0' : text;
}

/// A gain with its sign: `+6`, `-4`, `0`.
String formatDb(double value) => '${value > 0 ? '+' : ''}${formatGain(value)}';

/// The mpv `af` value for [bands] and [preamp], or `''` when flat.
///
/// With [includePreamp] false the `volume=<preamp>dB` stage is left out:
/// the libmpv bundled on Windows has no lavfi `volume` filter (docs/04).
String buildEqFilter({
  required List<double> bands,
  required double preamp,
  bool includePreamp = true,
}) {
  if (eqIsFlat(bands, preamp)) return '';
  final stages = [
    if (includePreamp && preamp != 0) 'volume=${formatGain(preamp)}dB',
    for (var i = 0; i < eqBandCount; i++)
      'equalizer=f=${eqBandFrequencies[i]}:t=o:w=1:g=${formatGain(bands[i])}',
  ];
  return 'lavfi=[${stages.join(',')}]';
}
