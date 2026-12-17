# 06 — Design spec

Inspired by the reference streaming player: dark, cinematic, content-first, with one
floating panel for settings. Dark by default; from P8-07 the app follows the system
light/dark setting, and the video player stays dark in both (ADR 0005). The light
palette is added to this doc in P8-07, before any code.

## Principles
1. **Video first.** Chrome fades out after 2.5s of no mouse movement while playing.
2. **One panel.** All settings live in one floating card that slides between pages.
3. **Calm accent.** One periwinkle accent for active state, nothing else colored.
4. **Big targets.** Min hit area 36×36; panel rows 44px.

## Tokens (`lib/core/theme/tokens.dart`)

### Color
| Token | Hex | Use |
|-------|-----|-----|
| `bg` | `#000000` | video background |
| `surface` | `#0E0F14` | app background (library, home) |
| `panel` | `#16171F` @ 96% | floating panel, menus |
| `panelBorder` | `#FFFFFF` @ 8% | 1px panel border |
| `tile` | `#20222C` | panel tiles, inputs |
| `tileHover` | `#2A2C38` | hover |
| `divider` | `#FFFFFF` @ 8% | |
| `textPrimary` | `#F2F3F7` | |
| `textSecondary` | `#9EA1AE` | labels, captions |
| `textTertiary` | `#7F8290` | min/max slider labels, column headings (was `#6B6E7B`, raised to 4.5:1 in P8-04) |
| `accent` | `#6E73D6` | toggles, slider fill, selected, primary button |
| `accentHover` | `#7F84E2` | |
| `accentFill` | `#5A5FC8` | filled (primary) button fill; white label 4.85:1 (P8-04) |
| `accentMuted` | `#6E73D6` @ 20% | selected row background |
| `progressTrack` | `#FFFFFF` @ 25% | seek bar track |
| `progressBuffered` | `#FFFFFF` @ 45% | |
| `success` | `#4CC38A` | |
| `warning` | `#F2B84B` | |
| `danger` | `#E5484D` | |
| `scrim` | gradient `#000` 0%→70% | top/bottom of video behind controls |

### Light palette (P8-07, ADR 0005) — proposed, for review
Used by Home, Music, Queue, Settings, the mini bar, Now Playing and dialogs when the
theme is light. The video player (`/player`, its panel, OSD and subtitles) keeps the dark
values above in both modes. Contrast is against `surface` / `tile` (WCAG AA needs 4.5:1
for text); every text color also passes on `tileHover` and `accentMuted`.

| Token | Light hex | Contrast | Use |
|-------|-----------|----------|-----|
| `bg` | `#000000` | – | video only, unchanged |
| `surface` | `#F6F7FA` | – | app background |
| `panel` | `#FFFFFF` @ 96% | – | menus, dialogs, cards |
| `panelBorder` | `#0E0F14` @ 10% | – | 1px border |
| `tile` | `#ECEDF2` | – | tiles, inputs, art placeholder |
| `tileHover` | `#E2E4EB` | – | hover |
| `divider` | `#0E0F14` @ 10% | – | |
| `textPrimary` | `#16171F` | 16.7 / 15.3 | |
| `textSecondary` | `#474A57` | 8.2 / 7.5 | labels, captions |
| `textTertiary` | `#5E6170` | 5.7 / 5.3 | slider min/max, hints |
| `accent` | `#5258C4` | 5.5 / 5.1; white on it 5.9 | toggles, sliders, selected, links |
| `accentHover` | `#454BB5` | 6.7 / 6.1; white on it 7.2 | |
| `accentMuted` | `#5258C4` @ 14% | – | selected row |
| `progressTrack` | `#0E0F14` @ 18% | – | mini bar / slider track |
| `progressBuffered` | `#0E0F14` @ 32% | – | |
| `success` | `#18704A` | 5.7 / 5.2 | |
| `warning` | `#855509` | 5.9 / 5.4 | |
| `danger` | `#B02E34` | 6.0 / 5.5 | |
| `segmentSelected` | `#FFFFFF` | – | selected segment on `tile` |
| `controlHover` | `#0E0F14` @ 6% | – | icon button hover |
| `knob` | `#FFFFFF` + 1px `divider` ring | – | slider knob |
| `subtitleBox`, `subtitleOutline`, scrims | unchanged | – | player only |

The light accent is a shade darker than the dark one (`#6E73D6`) so that white button
text and accent text both pass AA on a light background.

### Typography — Inter (bundled, OFL)
| Token | Size/line | Weight | Use |
|-------|-----------|--------|-----|
| `titleL` | 22/28 | 600 | Now Playing title |
| `title` | 16/22 | 500 | video title in top bar |
| `body` | 14/20 | 500 | rows, values |
| `bodyStrong` | 15/20 | 600 | tile values ("Auto", "English") |
| `caption` | 11/14 | 600, +0.6 letter-spacing, UPPERCASE | tile labels ("SUBTITLES") |
| `mono` | 13/18 | 500, tabular figures | time "20:32 / 2:36:31", offsets |

### Spacing (4pt)
`xs 4 · sm 8 · md 12 · lg 16 · xl 20 · xxl 24 · xxxl 32`

### Radius
`sm 6` (chips, inputs) · `md 10` (tiles) · `lg 16` (panel) · `pill 999` (toggles, sliders)

### Motion
| Token | Value | Use |
|-------|-------|-----|
| `fast` | 120ms easeOut | hover, press |
| `base` | 200ms easeOutCubic | panel page slide, fade controls |
| `slow` | 320ms easeOutCubic | Now Playing open |
Respect OS "reduce motion": durations → 0, no slides (crossfade).

### Elevation
Panel: shadow `0 12 32 rgba(0,0,0,.5)` + 1px `panelBorder`.

### Sizes (`LumeSizes`)
`minHit 36` · `controlIcon 22` · `sliderTrack 4` · `sliderKnob 14` (ring 2) ·
`seekBar 3` → `seekBarHover 5` · `seekBarHit 20` · `chapterGap 2` · `seekBarMargin 64` ·
`volumeSlider 88` (expanded width) · `focusRing 2` · `scrimHeight 180`.
Extra colors: `controlHover` `#FFFFFF14`, `knob` `#FFFFFF`.

## Components

### Floating panel
- Anchored bottom-right, 24px from right edge, 16px above control bar.
- Width 274, max height = 70% of window, scrolls inside.
- Padding 20. Pages slide horizontally (base). Header row on sub-pages:
  back arrow + title (`body` 600) + optional right action (e.g. "Customize", "Reset").
- Closes on: Esc, click outside, gear button again.

### Tile (2×2 grid on panel home)
- 105×62, radius md, bg `tile`, padding 12.
- Icon 12 + `caption` label in `textSecondary`; value below in `bodyStrong`.
- Hover `tileHover`; click → sub-page.

### Row
- 44h; leading icon 16 (`textSecondary`), label `body`, trailing chevron or control.
- Selected: check icon in `accent`.

### Toggle
- 36×20 pill; on = `accent` with white knob; off = `tile` with `textSecondary` knob.

### Segmented control
- Container `tile`, radius sm, padding 3; selected segment `#3A3C48`, `textPrimary`.
- Used for Speed and Zoom.

### Slider
- Track 4px `progressTrack`; fill `accent`; knob 14 white with 2px `accent` ring.
- Value at right of label (`body`, tabular). Min/max labels below in `caption`/`textTertiary`.
- Per-control reset icon (↺) appears when value ≠ default.

### Seek bar
- Full width minus 64px margins, 3px, grows to 5px on hover.
- Hover shows time bubble (and chapter name if present).
- Chapter ticks: 2px gaps. `SeekBar` takes chapter start times; they show once
  `PlayerState` carries chapters.
- Click seeks; drag moves a local position and seeks once on release.

### Control bar (bottom)
Left: Play · −10 · +10 · Volume (hover expands slider; dragging up unmutes) · time `mono`.
Right: Mini-player · Subtitles (CC) · Settings (gear) · Fullscreen. From P8-08 the CC
button opens the panel on the Subtitles page; the C key stays the quick show/hide.
A button whose feature isn't built yet is hidden, not shown dead.
Icons 22, color `textPrimary`, hover bg circle `#FFFFFF14`.

### Top bar
Back arrow (left) · title centered (`title`) · nothing on right in v1 (no cast).

### Toast
Bottom-center above control bar, `panel` bg, radius md, max 420w, auto-dismiss 3s,
optional action button in `accent`.

### Language list row (online subtitles)
Flag (16×12) · language name · right: count `textSecondary` + chevron.
Selected/loaded language: count + `accent` check.

### Album card
Square art radius md, title `body` 600 (1 line), artist `textSecondary` (1 line).
Grid min width 168.

### Track row
44h: # / play-on-hover · title + artist · album · duration `mono`. Playing row title in `accent`.

### Mini bar (music)
72h bottom bar: art 48 · title/artist · ⏮ ⏯ ⏭ · seek · volume · equalizer (accent while on) · lyrics · queue.

## Icons
Lucide (via `lucide_icons_flutter`) — consistent 1.75 stroke. Custom: 10s back/forward.

## Accessibility
- Every control has a `Semantics` label + tooltip with its shortcut.
- Visible focus ring: 2px `accent` outside the element.
- Contrast: text ≥ 4.5:1 on `panel`.
- Subtitles style is user-adjustable (size up to 100).

## Planned polish (Phase 8)
Found while testing on Linux (2026-12-13); details are designed in each task:
- **Layout (P8-09):** Settings is a narrow left column that leaves most of a wide window
  empty; content needs a max width with sensible centering or a second column, and the
  same page padding and header style on Home, Music and Settings.
- **Artwork (P8-10):** songs and albums with no cover (web downloads, DJ mixes) show a
  plain grey square today. Replace it with branded art built from the Lume mark: an
  album-disc style for albums and songs, an artist style for artists. "Unknown Artist"
  and "Unknown Album" read as missing data; show them quieter, and let very long mix
  titles wrap or truncate cleanly in rows, the mini bar and Now Playing.
- **Mark:** a signature Lume mark (the "light through a lens" idea below) used in the
  rail, empty states and placeholder art; P9-01 exports it as the app icon.

## App icon
Abstract "light through a lens": a rounded square, deep indigo→periwinkle gradient,
with a soft play-shaped light beam. No text. Export 16–1024px, .ico, .icns.

## Platform notes
- **Linux title bar:** GTK dark theme preference is set in `linux/runner/my_application.cc`
  via `gtk-application-prefer-dark-theme = TRUE`. P8-07 replaces this hard-coded
  preference so the title bar follows `ui.themeMode` (ADR 0005).
- **Windows/macOS title bars:** Need equivalent dark-mode handling (tracked for v1).
  On Windows, use `window_manager` with `WindowManager.setTitleBarStyle(TitleBarStyle.hidden)`
  + custom title bar, or DWM API for dark mode. On macOS, use `NSWindow.appearance`
  with `NSAppearanceNameDarkAqua` or SwiftUI hosting for native title bar.
