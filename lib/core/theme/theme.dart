import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The application theme for [palette], built entirely from tokens
/// (docs/06). [LumePalette.dark] by default; the app also builds
/// [LumePalette.light] and follows `ui.themeMode` (ADR 0005).
ThemeData lumeTheme([LumePalette palette = LumePalette.dark]) {
  final brightness = palette.brightness;
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: palette.accent,
        brightness: brightness,
      ).copyWith(
        primary: palette.accent,
        onPrimary: palette.onAccent,
        secondary: palette.accent,
        onSecondary: palette.onAccent,
        surface: palette.surface,
        onSurface: palette.textPrimary,
        onSurfaceVariant: palette.textSecondary,
        error: palette.danger,
        onError: palette.onAccent,
        outline: palette.divider,
        outlineVariant: palette.divider,
        surfaceContainerHighest: palette.tile,
      );
  final base = brightness == Brightness.dark
      ? Typography.material2021().white
      : Typography.material2021().black;

  // docs/06 — Accessibility: a 2px accent ring just outside a focused
  // button. Unfocused, null keeps each button's own border.
  BorderSide? ring(Set<WidgetState> states) =>
      states.contains(WidgetState.focused)
      ? BorderSide(
          color: palette.accent,
          width: LumeSizes.focusRing,
          strokeAlign: BorderSide.strokeAlignOutside,
        )
      : null;
  final focusRing = ButtonStyle(side: WidgetStateProperty.resolveWith(ring));

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: LumeType.fontFamily,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: palette.surface,
    canvasColor: palette.panel,
    textTheme: base
        .merge(
          const TextTheme(
            titleLarge: LumeType.titleL,
            titleMedium: LumeType.title,
            bodyMedium: LumeType.body,
            labelLarge: LumeType.bodyStrong,
            labelSmall: LumeType.caption,
          ),
        )
        .apply(
          bodyColor: palette.textPrimary,
          displayColor: palette.textPrimary,
        ),
    iconTheme: IconThemeData(color: palette.textSecondary),
    dividerTheme: DividerThemeData(color: palette.divider),
    iconButtonTheme: IconButtonThemeData(style: focusRing),
    // Text buttons are ink, not amber: amber is only for what plays (D-02).
    textButtonTheme: TextButtonThemeData(
      style: focusRing.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? palette.textTertiary
              : palette.textPrimary,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: focusRing.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? null
              : palette.textPrimary,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.disabled) ? null : palette.surface,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(style: focusRing),
    // A switch can't take an outside ring without moving its layout, so
    // a focused switch draws its track outline in accent at ring width.
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.focused) ? palette.accent : null,
      ),
      trackOutlineWidth: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.focused) ? LumeSizes.focusRing : null,
      ),
    ),
    // Selected segment: a lifted neutral, not a tint (docs/06, D-02).
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: focusRing.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.segmentSelected
              : palette.tile,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? palette.textPrimary
              : palette.textSecondary,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => ring(states) ?? BorderSide(color: palette.panelBorder),
        ),
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(style: focusRing),
    hoverColor: palette.tileHover,
    focusColor: palette.accentMuted,
    splashColor: palette.accentMuted,
    highlightColor: palette.accentMuted,
    extensions: [palette],
  );
}
