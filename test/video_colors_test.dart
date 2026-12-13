import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/video_colors.dart';

/// docs/04 — Brightness, Contrast, Saturation, Hue: UI → mpv mapping.
void main() {
  group('colorFilter (Linux vf)', () {
    String full(String b, String c, String s, String h) =>
        '@lumecolors:lavfi=[eq=brightness=$b:contrast=$c:saturation=$s,'
        'hue=h=$h]';

    test('defaults give no filter', () {
      expect(colorFilter(const VideoColors()), '');
    });

    test('brightness −100…100 → eq brightness −1…1', () {
      expect(
        colorFilter(const VideoColors(brightness: 50)),
        full('0.5', '1', '1', '0'),
      );
      expect(
        colorFilter(const VideoColors(brightness: -100)),
        full('-1', '1', '1', '0'),
      );
      expect(
        colorFilter(const VideoColors(brightness: 5)),
        full('0.05', '1', '1', '0'),
      );
    });

    test('contrast and saturation 0–200% → factor 0–2', () {
      expect(
        colorFilter(const VideoColors(contrast: 150)),
        full('0', '1.5', '1', '0'),
      );
      expect(
        colorFilter(const VideoColors(saturation: 0)),
        full('0', '1', '0', '0'),
      );
      expect(
        colorFilter(const VideoColors(contrast: 200, saturation: 125)),
        full('0', '2', '1.25', '0'),
      );
    });

    test('hue is chained after eq, in degrees', () {
      expect(
        colorFilter(const VideoColors(hue: -90)),
        full('0', '1', '1', '-90'),
      );
    });
  });

  group('colorFilterCommands (Linux, live changes)', () {
    test('one vf-command per changed value, aimed at eq or hue', () {
      expect(
        colorFilterCommands(
          const VideoColors(brightness: 10),
          const VideoColors(brightness: 20, saturation: 0, hue: 45),
        ),
        [
          ['vf-command', 'lumecolors', 'brightness', '0.2', 'eq'],
          ['vf-command', 'lumecolors', 'saturation', '0', 'eq'],
          ['vf-command', 'lumecolors', 'h', '45', 'hue'],
        ],
      );
    });

    test('contrast; nothing when unchanged', () {
      expect(
        colorFilterCommands(
          const VideoColors(hue: 1),
          const VideoColors(hue: 1, contrast: 80),
        ),
        [
          ['vf-command', 'lumecolors', 'contrast', '0.8', 'eq'],
        ],
      );
      expect(
        colorFilterCommands(
          const VideoColors(hue: 1),
          const VideoColors(hue: 1),
        ),
        isEmpty,
      );
    });
  });

  group('nativeColorProperties (Windows)', () {
    test('defaults are mpv neutral 0', () {
      expect(nativeColorProperties(const VideoColors()), {
        'brightness': '0',
        'contrast': '0',
        'saturation': '0',
        'hue': '0',
      });
    });

    test('contrast and saturation are % − 100; others map directly', () {
      expect(
        nativeColorProperties(
          const VideoColors(
            brightness: -40,
            contrast: 200,
            saturation: 0,
            hue: 180,
          ),
        ),
        {
          'brightness': '-40',
          'contrast': '100',
          'saturation': '-100',
          'hue': '180',
        },
      );
    });
  });

  test('copyWith clamps to each range', () {
    final c = const VideoColors().copyWith(
      brightness: 300,
      contrast: -5,
      saturation: 999,
      hue: -400,
    );
    expect(
      c,
      const VideoColors(
        contrast: 0,
        brightness: 100,
        saturation: 200,
        hue: -180,
      ),
    );
  });

  test('isDefault', () {
    expect(const VideoColors().isDefault, isTrue);
    expect(const VideoColors(hue: 1).isDefault, isFalse);
  });
}
