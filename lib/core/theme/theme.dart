import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Dark application theme built entirely from tokens (docs/06-DESIGN-SPEC.md).
///
/// Dark theme only in v1 — there is no light theme setting.
ThemeData lumeTheme() {
  final colorScheme =
      ColorScheme.fromSeed(
        seedColor: LumeColors.accent,
        brightness: Brightness.dark,
      ).copyWith(
        primary: LumeColors.accent,
        onPrimary: LumeColors.textPrimary,
        secondary: LumeColors.accent,
        onSecondary: LumeColors.textPrimary,
        surface: LumeColors.surface,
        onSurface: LumeColors.textPrimary,
        error: LumeColors.danger,
        onError: LumeColors.textPrimary,
        outline: LumeColors.divider,
      );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: LumeType.fontFamily,
    colorScheme: colorScheme,
    scaffoldBackgroundColor: LumeColors.surface,
    canvasColor: LumeColors.panel,
    textTheme: const TextTheme(
      titleLarge: LumeType.titleL,
      titleMedium: LumeType.title,
      bodyMedium: LumeType.body,
      labelLarge: LumeType.bodyStrong,
      labelSmall: LumeType.caption,
    ),
    iconTheme: const IconThemeData(color: LumeColors.textSecondary),
    dividerTheme: const DividerThemeData(color: LumeColors.divider),
    hoverColor: LumeColors.tileHover,
    focusColor: LumeColors.accentMuted,
    splashColor: LumeColors.accentMuted,
    highlightColor: LumeColors.accentMuted,
  );
}
