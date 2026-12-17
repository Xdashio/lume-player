import 'package:flutter/services.dart';

/// Loads the icon fonts (Phosphor Regular and Fill, Lume's own transport
/// glyphs) so goldens show real icons instead of boxes.
Future<void> loadIconFonts() => Future.wait([
  for (final (family, file) in [
    ('PhosphorRegular', 'Phosphor-Regular.ttf'),
    ('PhosphorFill', 'Phosphor-Fill.ttf'),
    ('LumeGlyphs', 'LumeGlyphs.ttf'),
  ])
    (FontLoader(family)..addFont(rootBundle.load('assets/fonts/$file'))).load(),
]);
