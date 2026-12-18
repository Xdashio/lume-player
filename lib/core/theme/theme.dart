import 'package:lume/core/theme/lume_icons.dart';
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
    dialogTheme: const DialogThemeData(barrierColor: LumeColors.dialogScrim),
    // docs/06 — Menu: one look for every menu (D-18). A focused item is
    // shown by its fill, since hover moves focus too; LumeMenu adds the
    // ring when the keys moved it.
    menuTheme: MenuThemeData(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(palette.panel),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(8),
        visualDensity: VisualDensity.standard,
        padding: const WidgetStatePropertyAll(EdgeInsets.all(LumeSpacing.xs)),
        side: WidgetStatePropertyAll(BorderSide(color: palette.panelBorder)),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(LumeRadius.md)),
          ),
        ),
      ),
      submenuIcon: WidgetStatePropertyAll(
        Icon(LumeIcons.chevronRight, size: 14, color: palette.textTertiary),
      ),
    ),
    menuButtonTheme: MenuButtonThemeData(
      style: ButtonStyle(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? palette.textTertiary
              : palette.textPrimary,
        ),
        iconColor: WidgetStatePropertyAll(palette.textSecondary),
        iconSize: const WidgetStatePropertyAll(16),
        textStyle: const WidgetStatePropertyAll(LumeType.body),
        minimumSize: const WidgetStatePropertyAll(Size(0, LumeSizes.menuItem)),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: LumeSpacing.md),
        ),
        // Hover moves focus, so the fill follows focus alone: while a
        // submenu holds, the item it passes over stays plain.
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? palette.controlHover
              : Colors.transparent,
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        visualDensity: VisualDensity.standard,
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(LumeRadius.sm)),
          ),
        ),
      ),
    ),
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
    // Ink text on a hairline: amber stays for Play (docs/06, D-02).
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: focusRing.copyWith(
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? palette.textTertiary
              : palette.textPrimary,
        ),
        iconColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? palette.textTertiary
              : palette.textSecondary,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => ring(states) ?? BorderSide(color: palette.divider),
        ),
      ),
    ),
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
              ? palette.onSegmentSelected
              : palette.textSecondary,
        ),
        side: WidgetStateProperty.resolveWith(
          (states) => ring(states) ?? BorderSide(color: palette.panelBorder),
        ),
      ),
    ),
    hoverColor: palette.tileHover,
    focusColor: palette.accentMuted,
    splashColor: palette.accentMuted,
    highlightColor: palette.accentMuted,
    extensions: [palette],
  );
}
