import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/art_colour.dart';
import 'package:lume/services/art_palette.dart';
import 'package:lume/services/cover_art.dart';
import 'package:lume/services/library_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

void main() {
  /// A [size] square cover: [main] with a [spot] block in one corner
  /// taking [spotShare] of its side.
  img.Image cover({
    required img.Color main,
    img.Color? spot,
    double spotShare = 0.4,
    int size = 64,
  }) {
    final image = img.Image(width: size, height: size)..clear(main);
    if (spot != null) {
      final side = (size * spotShare).round();
      img.fillRect(image, x1: 0, y1: 0, x2: side, y2: side, color: spot);
    }
    return image;
  }

  group('paletteOf', () {
    test('the colour covering most of the cover is its base', () {
      final palette = paletteOf(
        cover(
          main: img.ColorRgb8(20, 40, 120),
          spot: img.ColorRgb8(230, 60, 40),
        ),
      );
      expect(palette.base, const Color(0xFF142878));
    });

    test('a smaller but brighter colour is its vivid one', () {
      final palette = paletteOf(
        cover(
          main: img.ColorRgb8(60, 60, 64),
          spot: img.ColorRgb8(230, 60, 40),
        ),
      );
      expect(palette.base, const Color(0xFF3C3C40));
      expect(palette.vivid, const Color(0xFFE63C28));
    });

    test('a grey cover with a speck of colour stays grey', () {
      final palette = paletteOf(
        cover(
          main: img.ColorRgb8(120, 120, 120),
          spot: img.ColorRgb8(230, 60, 40),
          spotShare: 0.1,
        ),
      );
      expect(palette.vivid, palette.base);
    });

    test('wash and glow keep the hue but stay mid-dark and calm', () {
      const palette = ArtPalette(
        base: Color(0xFFFFF4E0),
        vivid: Color(0xFFFF0000),
      );
      final wash = HSLColor.fromColor(palette.wash);
      final glow = HSLColor.fromColor(palette.glow);
      expect(wash.lightness, closeTo(0.52, 0.01));
      expect(glow.lightness, closeTo(0.5, 0.01));
      expect(glow.saturation, closeTo(0.62, 0.01));
      expect(glow.hue, closeTo(0, 1));
      final dark = HSLColor.fromColor(
        const ArtPalette(
          base: Color(0xFF050505),
          vivid: Color(0xFF050505),
        ).wash,
      );
      expect(dark.lightness, closeTo(0.32, 0.01));
      expect(dark.saturation, 0);
    });

    test('a black cover with colour on it washes in that colour', () {
      const palette = ArtPalette(
        base: Color(0xFF111111),
        vivid: Color(0xFFE0480F),
      );
      expect(palette.wash, palette.glow);
      const grey = ArtPalette(
        base: Color(0xFF111111),
        vivid: Color(0xFF181818),
      );
      expect(HSLColor.fromColor(grey.wash).saturation, 0);
    });

    test('a palette reads back as it was written', () {
      const palette = ArtPalette(
        base: Color(0xFF142878),
        vivid: Color(0xFFE63C28),
      );
      expect(palette.toString(), '#142878 #e63c28');
      expect(ArtPalette.parse(palette.toString()), palette);
      expect(ArtPalette.parse('#142878'), isNull);
      expect(ArtPalette.parse('red blue'), isNull);
    });
  });

  group('palette cache', () {
    late Directory dir;
    late String artDir;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('lume_palette_');
      artDir = p.join(dir.path, 'art');
    });

    tearDown(() => dir.deleteSync(recursive: true));

    String song(String name) {
      final folder = Directory(p.join(dir.path, name))
        ..createSync(recursive: true);
      File('test/fixtures/tone.mp3').copySync(p.join(folder.path, '01.mp3'));
      File(p.join(folder.path, 'cover.png')).writeAsBytesSync(
        img.encodePng(cover(main: img.ColorRgb8(20, 40, 120))),
      );
      return p.join(folder.path, '01.mp3');
    }

    test('caching a cover writes its palette beside it', () {
      final hash = findCover([song('A')], artDir)!;
      final saved = paletteFile(artDir, hash);
      expect(saved.existsSync(), isTrue);
      final palette = ArtPalette.parse(saved.readAsStringSync())!;
      // JPEG shifts a channel by a step or two.
      expect((palette.base.b * 255).round(), closeTo(120, 4));
    });

    test('a cover cached before D-14 gets its palette on first read', () {
      final hash = findCover([song('A')], artDir)!;
      paletteFile(artDir, hash).deleteSync();
      final palette = loadPalette(artDir, hash);
      expect(palette, isNotNull);
      expect(paletteFile(artDir, hash).existsSync(), isTrue);
      expect(loadPalette(artDir, hash), palette);
    });

    test('no cover, no palette', () {
      expect(loadPalette(artDir, 'missing'), isNull);
    });
  });

  group('art colour widgets', () {
    const palette = ArtPalette(
      base: Color(0xFF142878),
      vivid: Color(0xFFE63C28),
    );

    Future<void> pump(WidgetTester tester, Widget child, {String? hash}) =>
        tester.pumpWidget(
          ProviderScope(
            overrides: [
              artPaletteProvider.overrideWith(
                (ref, hash) async => hash == 'h' ? palette : null,
              ),
            ],
            child: MaterialApp(
              theme: lumeTheme(),
              home: Scaffold(body: child),
            ),
          ),
        );

    testWidgets('a page with a cover gets a band of its colour', (
      tester,
    ) async {
      await pump(tester, const ArtBand(artHash: 'h'));
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byKey(const Key('art-band'))).height,
        LumeArtColour.bandHeight,
      );
    });

    test('the band rises out of the surface under the toolbar, is the cover '
        'colour near the top and the surface at the foot', () {
      const surface = Color(0xFF101010);
      final band = ArtPicture.band(surface, palette, 0.5);
      expect(band.colourAt(0, 0), surface);
      final peak = band.colourAt(0, LumeArtColour.bandRise);
      final full = Color.lerp(surface, palette.wash, 0.5)!;
      expect(peak.r, closeTo(full.r, 0.03));
      expect(peak.g, closeTo(full.g, 0.03));
      expect(peak.b, closeTo(full.b, 0.03));
      expect(band.colourAt(0, 1), surface);
      // Opaque, so it needs no blending (some GL drivers cut faint ones).
      final bytes = band.pixels();
      expect(bytes.length, 64 * 4);
      expect(bytes[3], 0xFF);
    });

    test('the wash glows top left and fades to the surface between', () {
      const surface = Color(0xFF101010);
      final wash = ArtPicture.wash(surface, palette, 0.5);
      final topLeft = wash.colourAt(0.1, 0.05);
      expect(topLeft.r, greaterThan(topLeft.b));
      expect(wash.colourAt(1, 0).r, closeTo(surface.r, 0.02));
      expect(wash.colourAt(0.95, 1), isNot(surface));
    });

    testWidgets('no cover, no band or wash', (tester) async {
      await pump(
        tester,
        const Column(
          children: [
            ArtBand(artHash: null),
            Expanded(child: ArtWash(artHash: 'other')),
          ],
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('art-band')), findsNothing);
      expect(find.byKey(const Key('art-wash')), findsNothing);
    });

    testWidgets('Now Playing gets a wash of the cover colours', (tester) async {
      await pump(tester, const ArtWash(artHash: 'h'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('art-wash')), findsOneWidget);
    });
  });

  test('the wash grain is faint, even and the same every time (D-16)', () {
    final a = grainPixels();
    expect(a.length, LumeArtColour.grainTile * LumeArtColour.grainTile * 4);
    expect(a, grainPixels());
    var sum = 0;
    for (var i = 0; i < a.length; i += 4) {
      expect(a[i + 3], LumeArtColour.grainAlpha);
      expect(a[i], a[i + 1]);
      sum += a[i];
    }
    // Premultiplied: never brighter than its alpha allows, and mid grey
    // on average, so it neither lightens nor darkens the wash.
    expect(a.every((b) => b <= LumeArtColour.grainAlpha), isTrue);
    expect(sum / (a.length / 4), closeTo(LumeArtColour.grainAlpha / 2, 0.2));
  });
}
