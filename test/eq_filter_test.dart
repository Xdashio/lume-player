import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/equalizer/application/eq_filter.dart';

/// docs/04 — Equalizer: pure filter-string builder, 10 bands, preamp,
/// presets, clamping.
void main() {
  group('eqBandFrequencies', () {
    test('has 10 bands from 31 Hz to 16 kHz', () {
      expect(eqBandFrequencies, [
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
      ]);
    });
  });

  group('clampBand', () {
    test('clamps to [-12, 12]', () {
      expect(clampBand(-20), equals(-12));
      expect(clampBand(-12), equals(-12));
      expect(clampBand(0), equals(0));
      expect(clampBand(12), equals(12));
      expect(clampBand(20), equals(12));
    });
  });

  group('clampPreamp', () {
    test('clamps to [-12, 12]', () {
      expect(clampPreamp(-20), equals(-12));
      expect(clampPreamp(-12), equals(-12));
      expect(clampPreamp(0), equals(0));
      expect(clampPreamp(12), equals(12));
      expect(clampPreamp(20), equals(12));
    });
  });

  group('formatDb', () {
    test('formats gains with sign and no trailing zeros', () {
      expect(formatDb(6), '+6');
      expect(formatDb(-4), '-4');
      expect(formatDb(0), '0');
      expect(formatDb(2.5), '+2.5');
      expect(formatDb(-7.5), '-7.5');
      expect(formatDb(12), '+12');
      expect(formatDb(-12), '-12');
    });
  });

  group('formatGain', () {
    test('formats gains with no trailing zeros', () {
      expect(formatGain(6), '6');
      expect(formatGain(-4), '-4');
      expect(formatGain(0), '0');
      expect(formatGain(2.50), '2.5');
      expect(formatGain(-7.50), '-7.5');
      expect(formatGain(10), '10');
    });
  });

  group('eqIsFlat', () {
    test('all zeros and zero preamp is flat', () {
      expect(eqIsFlat(List<double>.filled(10, 0), 0), isTrue);
    });

    test('non-zero band is not flat', () {
      expect(eqIsFlat([6, 0, 0, 0, 0, 0, 0, 0, 0, 0], 0), isFalse);
    });

    test('non-zero preamp is not flat', () {
      expect(eqIsFlat(List<double>.filled(10, 0), 3), isFalse);
    });

    test('wrong number of bands is not flat', () {
      expect(eqIsFlat([0, 0, 0], 0), isFalse);
    });
  });

  group('eqPresets', () {
    test('returns 10 presets including Flat first', () {
      final presets = eqPresets();
      expect(presets.length, equals(10));
      expect(presets.first.name, equals('Flat'));
    });

    test('every preset has exactly 10 bands', () {
      for (final preset in eqPresets()) {
        expect(preset.bands.length, equals(eqBandCount));
      }
    });

    test('Flat is all zeros with no preamp', () {
      final flat = eqPresetByName('Flat');
      expect(flat.bands, equals(List<double>.filled(10, 0)));
      expect(flat.preamp, equals(0));
    });

    test('Bass Boost boosts low bands', () {
      final bass = eqPresetByName('Bass Boost');
      expect(bass.bands.sublist(0, 4), [6, 6, 4, 2]);
      expect(bass.bands.sublist(4), [0, 0, 0, 0, 0, 0]);
      expect(bass.preamp, equals(0));
    });

    test('Treble Boost boosts high bands', () {
      final treble = eqPresetByName('Treble Boost');
      expect(treble.bands.sublist(0, 6), [0, 0, 0, 0, 0, 0]);
      expect(treble.bands.sublist(6), [2, 4, 6, 6]);
      expect(treble.preamp, equals(0));
    });

    test('unknown name falls back to Flat', () {
      expect(eqPresetByName('Nope'), equals(eqPresetByName('Flat')));
    });
  });

  group('buildEqFilter', () {
    test('flat bands and zero preamp returns empty string', () {
      expect(
        buildEqFilter(bands: List<double>.filled(10, 0), preamp: 0),
        equals(''),
      );
    });

    test('builds full chain with preamp on Linux', () {
      final filter = buildEqFilter(
        bands: [6, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        preamp: 3,
        includePreamp: true,
      );
      expect(
        filter,
        equals(
          'lavfi=[volume=3dB,equalizer=f=31:t=o:w=1:g=6,'
          'equalizer=f=62:t=o:w=1:g=0,'
          'equalizer=f=125:t=o:w=1:g=0,'
          'equalizer=f=250:t=o:w=1:g=0,'
          'equalizer=f=500:t=o:w=1:g=0,'
          'equalizer=f=1000:t=o:w=1:g=0,'
          'equalizer=f=2000:t=o:w=1:g=0,'
          'equalizer=f=4000:t=o:w=1:g=0,'
          'equalizer=f=8000:t=o:w=1:g=0,'
          'equalizer=f=16000:t=o:w=1:g=0]',
        ),
      );
    });

    test('omits preamp stage when includePreamp is false (Windows)', () {
      final filter = buildEqFilter(
        bands: [0, 0, 0, 0, 0, 0, 0, 0, 0, 6],
        preamp: 3,
        includePreamp: false,
      );
      expect(filter.startsWith('lavfi=[equalizer='), isTrue);
      expect(filter.contains('volume='), isFalse);
    });

    test('formats negative and fractional gains', () {
      final filter = buildEqFilter(
        bands: [-6, 0, 0, 0, 0, 0, 0, 0, 0, 0],
        preamp: -3,
        includePreamp: true,
      );
      expect(filter.contains('g=-6'), isTrue);
      expect(filter.contains('volume=-3dB'), isTrue);
    });

    test('still returns empty when preamp is zero but bands are flat', () {
      expect(
        buildEqFilter(
          bands: List<double>.filled(10, 0),
          preamp: 0,
          includePreamp: true,
        ),
        equals(''),
      );
    });
  });
}
