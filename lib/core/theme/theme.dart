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

  // docs/06 — Accessibility: a 2px accent ring just outside a focused
  // button. Unfocused, null keeps each button's own border.
  BorderSide? ring(Set<WidgetState> states) =>
      states.contains(WidgetState.focused)
      ? const BorderSide(
          color: LumeColors.accent,
          width: LumeSizes.focusRing,
          strokeAlign: BorderSide.strokeAlignOutside,
        )
      : null;
  final focusRing = ButtonStyle(side: WidgetStateProperty.resolveWith(ring));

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
    iconButtonTheme: IconButtonThemeData(style: focusRing),
    textButtonTheme: TextButtonThemeData(style: focusRing),
    filledButtonTheme: FilledButtonThemeData(
      style: focusRing.copyWith(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? null
              : LumeColors.accentFill,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(style: focusRing),
    // A switch can't take an outside ring without moving its layout, so
    // a focused switch draws its track outline in accent at ring width.
    switchTheme: SwitchThemeData(
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.focused) ? LumeColors.accent : null,
      ),
      trackOutlineWidth: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.focused) ? LumeSizes.focusRing : null,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(style: focusRing),
    menuButtonTheme: MenuButtonThemeData(style: focusRing),
    hoverColor: LumeColors.tileHover,
    focusColor: LumeColors.accentMuted,
    splashColor: LumeColors.accentMuted,
    highlightColor: LumeColors.accentMuted,
  );
}
