# Phase 8 — Polish

## P8-01 — Mini-player
```
Task P8-01, branch p8/01-mini-player.
Read docs/07 (Mini-player).
- P key / button: resize to 400×225, always-on-top, frameless; hover controls; restore
  to previous bounds; remember mini bounds (ui.miniPlayerBounds).
```

## P8-02 — Settings screen
```
Task P8-02, branch p8/02-settings.
Read docs/07 (Settings table) and docs/03 (settings keys).
- All sections; every key editable; Reset to defaults; About with licenses
  (showLicensePage + THIRD_PARTY_NOTICES) and "Open log folder".
```

## P8-03 — Folder playlist, screenshot, context menu
```
Task P8-03, branch p8/03-video-extras.
- N / Shift+N next/previous video in same folder (natural sort); auto-next at EOF for episodes.
- S screenshot to <Pictures>/Lume with toast "Show in folder".
- Right-click video context menu per docs/08.
```

## P8-04 — Accessibility
```
Task P8-04, branch p8/04-a11y.
Read docs/06 (Accessibility).
- Semantics labels + tooltips with shortcuts on every control; focus rings; full keyboard
  traversal of panel and library; reduce-motion support. List gaps found + fixed.
```

## P8-05 — Performance
```
Task P8-05, branch p8/05-perf.
Read docs/01 (Non-functional requirements).
- Measure each target in --release with DevTools; fix the misses (rebuild scopes,
  const widgets, list virtualization, isolate work). Report numbers in the PR.
```

## P8-06 — Errors & empty states
```
Task P8-06, branch p8/06-states.
- Audit every screen/panel for loading, empty, error, offline states; consistent toasts
  (docs/06); unsupported/corrupt file handling; missing-file handling for recent items.
```

## P8-07 · Follow the system light/dark theme
```
Task P8-07, branch p8/07-system-theme.
Read docs/adr/0005-system-theme.md, docs/06 (Tokens, Platform notes), docs/03 (ui.themeMode),
docs/07 (Settings · General).
- First, in docs/06: a light palette for every color token, text at WCAG AA contrast.
  Get it reviewed before writing code.
- Theme-aware tokens: a ThemeExtension with dark + light values read from context;
  replace direct LumeColors.* use in widgets. Sizes, spacing and type stay as they are.
- ui.themeMode (system/dark/light, default system) in SettingsService; MaterialApp
  themeMode follows it and switches live when the OS setting changes. Theme picker in
  Settings · General.
- The video player (/player, panel, OSD, subtitles) stays dark in both modes.
- Native title bars follow the mode (Linux: replace the hard-coded GTK dark preference;
  Windows/macOS: note what is unverified).
- Light variants of the golden tests for screens that follow the theme; tests for the
  setting and the live switch.
```
