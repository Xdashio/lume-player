import 'package:lume/core/theme/palette.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:material_ui/material_ui.dart';

/// Whether [value] is the scanner's stand-in for a missing tag
/// ("Unknown Artist", "Unknown Album").
bool isUnknownTag(String value) =>
    value == unknownArtist || value == unknownAlbum;

/// The colour for a tag shown in [normal]: one step quieter when the tag is
/// missing, so "Unknown Artist" doesn't read like a real name (P8-10).
Color tagColor(String value, Color normal) {
  if (!isUnknownTag(value)) return normal;
  for (final palette in const [LumePalette.dark, LumePalette.light]) {
    if (normal == palette.textPrimary) return palette.textSecondary;
    if (normal == palette.textSecondary) return palette.textTertiary;
  }
  return normal;
}
