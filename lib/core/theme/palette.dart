import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Lume's colors for one brightness (docs/06 — Color, Light palette;
/// ADR 0005). Widgets read it with `context.lume` so they follow the
/// theme; the video player keeps [dark] in both modes.
@immutable
class LumePalette extends ThemeExtension<LumePalette> {
  /// Creates a palette.
  const LumePalette({
    required this.brightness,
    required this.surface,
    required this.chrome,
    required this.panel,
    required this.panelBorder,
    required this.tile,
    required this.tileHover,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentHover,
    required this.accentMuted,
    required this.onAccent,
    required this.progressTrack,
    required this.progressBuffered,
    required this.success,
    required this.warning,
    required this.danger,
    required this.segmentSelected,
    required this.onSegmentSelected,
    required this.controlHover,
    required this.knob,
    required this.knobBorder,
  });

  /// The dark palette: the values in [LumeColors].
  static const dark = LumePalette(
    brightness: Brightness.dark,
    surface: LumeColors.surface,
    chrome: LumeColors.chrome,
    panel: LumeColors.panel,
    panelBorder: LumeColors.panelBorder,
    tile: LumeColors.tile,
    tileHover: LumeColors.tileHover,
    divider: LumeColors.divider,
    textPrimary: LumeColors.textPrimary,
    textSecondary: LumeColors.textSecondary,
    textTertiary: LumeColors.textTertiary,
    accent: LumeColors.accent,
    accentHover: LumeColors.accentHover,
    accentMuted: LumeColors.accentMuted,
    onAccent: LumeColors.onAccent,
    progressTrack: LumeColors.progressTrack,
    progressBuffered: LumeColors.progressBuffered,
    success: LumeColors.success,
    warning: LumeColors.warning,
    danger: LumeColors.danger,
    segmentSelected: LumeColors.segmentSelected,
    onSegmentSelected: LumeColors.textPrimary,
    controlHover: LumeColors.controlHover,
    knob: LumeColors.knob,
    knobBorder: Color(0x00000000),
  );

  /// The light palette (docs/06 — Light palette). Text passes WCAG AA on
  /// `surface`, `chrome`, `tile` and `tileHover`.
  static const light = LumePalette(
    brightness: Brightness.light,
    surface: Color(0xFFF6F6F3),
    chrome: Color(0xFFECECE8),
    panel: Color(0xF5FFFFFF),
    panelBorder: Color(0x1F161616),
    tile: Color(0xFFECECE8),
    tileHover: Color(0xFFE2E2DD),
    divider: Color(0x1F161616),
    textPrimary: Color(0xFF161616),
    textSecondary: Color(0xFF55554F),
    textTertiary: Color(0xFF63635E),
    accent: Color(0xFF9A5404),
    accentHover: Color(0xFF844803),
    accentMuted: Color(0x0F161616),
    onAccent: Color(0xFFFFFFFF),
    progressTrack: Color(0x2E161616),
    progressBuffered: Color(0x52161616),
    success: Color(0xFF18704A),
    warning: Color(0xFF735C00),
    danger: Color(0xFFB3261E),
    // Ink fill, so the pick reads at a glance (UX-10).
    segmentSelected: Color(0xFF161616),
    onSegmentSelected: Color(0xFFFFFFFF),
    controlHover: Color(0x0F161616),
    knob: Color(0xFFFFFFFF),
    knobBorder: Color(0x1F161616),
  );

  /// Dark or light.
  final Brightness brightness;

  /// App background (library, home).
  final Color surface;

  /// Sidebar and play bar: one shared colour.
  final Color chrome;

  /// Floating panel, menus, dialogs.
  final Color panel;

  /// 1px panel border.
  final Color panelBorder;

  /// Tiles, inputs, art placeholders.
  final Color tile;

  /// Tile hover.
  final Color tileHover;

  /// Dividers.
  final Color divider;

  /// Primary text.
  final Color textPrimary;

  /// Labels, captions.
  final Color textSecondary;

  /// Slider min/max labels, hints.
  final Color textTertiary;

  /// Lamp amber, only for what is playing or active (docs/06 — Color).
  final Color accent;

  /// Accent hover.
  final Color accentHover;

  /// Selected row background: a neutral shift, not an accent tint.
  final Color accentMuted;

  /// Text and icons drawn on [accent] (buttons, the rail logo).
  final Color onAccent;

  /// Slider / progress track.
  final Color progressTrack;

  /// Buffered range.
  final Color progressBuffered;

  /// Success state.
  final Color success;

  /// Warning state.
  final Color warning;

  /// Danger / error state.
  final Color danger;

  /// Selected segment in a segmented control.
  final Color segmentSelected;

  /// Text on [segmentSelected].
  final Color onSegmentSelected;

  /// Hover circle behind icon buttons.
  final Color controlHover;

  /// Slider knob.
  final Color knob;

  /// Ring around the knob, so a white knob shows on a light track.
  final Color knobBorder;

  /// Whether this is the dark palette.
  bool get isDark => brightness == Brightness.dark;

  @override
  LumePalette copyWith() => this;

  @override
  LumePalette lerp(LumePalette? other, double t) {
    if (other == null) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return LumePalette(
      brightness: t < 0.5 ? brightness : other.brightness,
      surface: c(surface, other.surface),
      chrome: c(chrome, other.chrome),
      panel: c(panel, other.panel),
      panelBorder: c(panelBorder, other.panelBorder),
      tile: c(tile, other.tile),
      tileHover: c(tileHover, other.tileHover),
      divider: c(divider, other.divider),
      textPrimary: c(textPrimary, other.textPrimary),
      textSecondary: c(textSecondary, other.textSecondary),
      textTertiary: c(textTertiary, other.textTertiary),
      accent: c(accent, other.accent),
      accentHover: c(accentHover, other.accentHover),
      accentMuted: c(accentMuted, other.accentMuted),
      onAccent: c(onAccent, other.onAccent),
      progressTrack: c(progressTrack, other.progressTrack),
      progressBuffered: c(progressBuffered, other.progressBuffered),
      success: c(success, other.success),
      warning: c(warning, other.warning),
      danger: c(danger, other.danger),
      segmentSelected: c(segmentSelected, other.segmentSelected),
      onSegmentSelected: c(onSegmentSelected, other.onSegmentSelected),
      controlHover: c(controlHover, other.controlHover),
      knob: c(knob, other.knob),
      knobBorder: c(knobBorder, other.knobBorder),
    );
  }
}

/// Reads the current [LumePalette].
extension LumePaletteContext on BuildContext {
  /// The palette of the nearest theme; dark when none is set.
  LumePalette get lume =>
      Theme.of(this).extension<LumePalette>() ?? LumePalette.dark;
}
