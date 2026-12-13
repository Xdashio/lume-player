# ADR 0005 · Follow the system light/dark theme

**Status:** Accepted · 2026-12-13

## Context
v1 was planned as dark only (docs/01, docs/06), with a light theme left for v2.
Most laptops Lume targets switch between light and dark mode, often on a schedule.
A dark-only app looks out of place when the rest of the desktop is light, and the
owner wants Lume to follow the machine rather than force one look.

Today every color is a fixed dark value in `lib/core/theme/tokens.dart`, used
directly as `LumeColors.*` in about 46 files, and 19 golden images are dark only.

## Options
1. **Stay dark only in v1.** No work; Lume ignores the system setting.
2. **Follow the system, with an override.** A light palette next to the dark one;
   `ui.themeMode` = `system` (default) / `dark` / `light`; the app switches live when
   the OS setting changes.
3. **Light only as a manual setting.** Simpler, but doesn't do what was asked.

## Decision
Option 2, built as task **P8-07** in Phase 8 (after P8-02 Settings, before the
Phase 9 release work).

- Default `ui.themeMode` is `system`: `MaterialApp.themeMode` follows the platform
  brightness and updates without a restart.
- Colors move from fixed constants to a theme-aware palette (a `ThemeExtension`
  with dark and light values) read through the build context; widgets stop using
  `LumeColors.*` constants directly.
- **The video player stays dark in both modes** (`/player`, its panel and OSD), like
  other players: light chrome around a video distracts. The mini bar, Home, Music,
  Queue, Settings and dialogs follow the theme.
- The light palette is designed in docs/06 first, with WCAG AA contrast for text.
- Native title bars follow the same mode on Linux, Windows and macOS.

## Consequences
- "Light theme" leaves the v1 out-of-scope lists (AGENTS.md, docs/01, docs/11).
- P8-07 touches many widget files, so it lands after P8-01 to P8-06 to avoid
  conflicts with them.
- Golden tests gain a light variant for each screen that follows the theme.
- One more settings key: `ui.themeMode` (docs/03), shown under General (docs/07).
