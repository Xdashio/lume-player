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
    hoverColor: palette.tileHover,
    focusColor: palette.accentMuted,
    splashColor: palette.accentMuted,
    highlightColor: palette.accentMuted,
    extensions: [palette],
  );
}
