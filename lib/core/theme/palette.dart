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
    required this.controlHover,
    required this.knob,
    required this.knobBorder,
  });

  /// The dark palette: the values in [LumeColors].
  static const dark = LumePalette(
    brightness: Brightness.dark,
    surface: LumeColors.surface,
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
    onAccent: Color(0xFFFFFFFF),
    progressTrack: LumeColors.progressTrack,
    progressBuffered: LumeColors.progressBuffered,
    success: LumeColors.success,
    warning: LumeColors.warning,
    danger: LumeColors.danger,
    segmentSelected: LumeColors.segmentSelected,
    controlHover: LumeColors.controlHover,
    knob: LumeColors.knob,
    knobBorder: Color(0x00000000),
  );

  /// The light palette (docs/06 — Light palette). Text passes WCAG AA on
  /// `surface`, `tile`, `tileHover` and `accentMuted`.
  static const light = LumePalette(
    brightness: Brightness.light,
    surface: Color(0xFFF6F7FA),
    panel: Color(0xF5FFFFFF),
    panelBorder: Color(0x1A0E0F14),
    tile: Color(0xFFECEDF2),
    tileHover: Color(0xFFE2E4EB),
    divider: Color(0x1A0E0F14),
    textPrimary: Color(0xFF16171F),
    textSecondary: Color(0xFF474A57),
    textTertiary: Color(0xFF5E6170),
    accent: Color(0xFF5258C4),
    accentHover: Color(0xFF454BB5),
    accentMuted: Color(0x245258C4),
    onAccent: Color(0xFFFFFFFF),
    progressTrack: Color(0x2E0E0F14),
    progressBuffered: Color(0x520E0F14),
    success: Color(0xFF18704A),
    warning: Color(0xFF855509),
    danger: Color(0xFFB02E34),
    segmentSelected: Color(0xFFFFFFFF),
    controlHover: Color(0x0F0E0F14),
    knob: Color(0xFFFFFFFF),
    knobBorder: Color(0x1A0E0F14),
  );

  /// Dark or light.
  final Brightness brightness;

  /// App background (library, home).
  final Color surface;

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

  /// Toggles, slider fill, selected, primary button.
  final Color accent;

  /// Accent hover.
  final Color accentHover;

  /// Selected row background.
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
