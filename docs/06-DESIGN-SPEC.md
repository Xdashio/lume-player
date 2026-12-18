# 06 — Design spec

Inspired by the reference streaming player: dark, cinematic, content-first, with one
floating panel for settings. Dark by default; from P8-07 the app follows the system
light/dark setting, and the video player stays dark in both (ADR 0005). The light
palette is added to this doc in P8-07, before any code.

## Principles
1. **Video first.** Chrome fades out after 2.5s of no mouse movement while playing.
2. **One panel.** All settings live in one floating card that slides between pages.
3. **Calm accent.** One amber accent ("Lamp", D-02), only for what is playing or active:
   the Play button, seek and volume fill, the active nav item, the now-playing row, the
   active tab underline, toggles that are on. Selection is a neutral surface shift plus a
   heavier weight, never an accent tint.
4. **Big targets.** Min hit area 36×36; panel rows 44px.

## Tokens (`lib/core/theme/tokens.dart`)

### Color
Lamp direction (D-01c mocks, picked Dec 17; D-02). Dark values; the light ones are below.
Contrast is against `surface` / `tile` (WCAG AA needs 4.5:1 for text).

| Token | Hex | Contrast | Use |
|-------|-----|----------|-----|
| `bg` | `#000000` | – | video background |
| `surface` | `#131313` | – | app background (library, home) |
| `chrome` | `#0D0D0D` | – | sidebar and play bar, one shared colour |
| `panel` | `#1B1B1B` @ 96% | – | floating panel, menus |
| `panelBorder` | `#FFFFFF` @ 8% | – | 1px panel border |
| `tile` | `#1F1F1F` | – | panel tiles, inputs |
| `tileHover` | `#282828` | – | hover |
| `divider` | `#FFFFFF` @ 8% | – | |
| `textPrimary` | `#EDEDEA` | 15.8 / 14.1 | |
| `textSecondary` | `#A3A39D` | 7.3 / 6.5 | labels, captions |
| `textTertiary` | `#93938D` | 6.0 / 5.3 | slider min/max, hints |
| `accent` | `#F2A541` | 9.1 / 8.0 | playing or active only (see Principles) |
| `accentHover` | `#F5B661` | 10.4 / 9.2 | |
| `onAccent` | `#1A1205` | 9.0 on accent | text and icons on amber |

Filled (primary) buttons are neutral, not amber: `textPrimary` fill with a `surface`
label (about 15:1). This replaces P8-04's `accentFill`.
| `accentMuted` | `#FFFFFF` @ 7% | – | selected row: neutral shift, not a tint |
| `progressTrack` | `#FFFFFF` @ 25% | – | seek bar track |
| `progressBuffered` | `#FFFFFF` @ 45% | – | |
| `success` | `#4CC38A` | 8.4 / 7.4 | |
| `warning` | `#E8C547` | 11.1 | yellow, kept apart from the amber accent |
| `danger` | `#F07067` | 6.4 / 5.7 | |
| `segmentSelected` | `#333333` | – | selected segment, `textPrimary` text |
| `scrim` | gradient `#000` 0%→70% (bottom); top 80%→45%→0% so the title reads on bright video (UX-03) | – | top/bottom of video behind controls |

### Light palette (P8-07, ADR 0005; Lamp in D-02)
Used by Home, Music, Queue, Settings, the mini bar, Now Playing and dialogs when the
theme is light. The video player (`/player`, its panel, menus, OSD and subtitles) keeps
the dark values above in both modes (user, Dec 17: "Keep player dark").

| Token | Light hex | Contrast | Use |
|-------|-----------|----------|-----|
| `bg` | `#000000` | – | video only, unchanged |
| `surface` | `#F6F6F3` | – | app background |
| `chrome` | `#ECECE8` | – | sidebar and play bar |
| `panel` | `#FFFFFF` @ 96% | – | menus, dialogs, cards |
| `panelBorder` | `#161616` @ 12% | – | 1px border |
| `tile` | `#ECECE8` | – | tiles, inputs, art placeholder |
| `tileHover` | `#E2E2DD` | – | hover |
| `divider` | `#161616` @ 12% | – | |
| `textPrimary` | `#161616` | 16.7 / 15.3 | |
| `textSecondary` | `#55554F` | 6.9 / 6.3 | labels, captions |
| `textTertiary` | `#63635E` | 5.6 / 5.1 | slider min/max, hints |
| `accent` | `#9A5404` | 5.3 / 4.9; white on it 5.8 | playing or active only |
| `accentHover` | `#844803` | 6.7 / 6.1; white on it 7.2 | |
| `accentMuted` | `#161616` @ 6% | – | selected row |
| `progressTrack` | `#161616` @ 18% | – | mini bar / slider track |
| `progressBuffered` | `#161616` @ 32% | – | |
| `success` | `#18704A` | 5.6 / 5.1 | |
| `warning` | `#735C00` | 6.0 | |
| `danger` | `#B3261E` | 6.0 / 5.5 | |
| `segmentSelected` | `#161616` | – | selected segment: ink fill, `onSegmentSelected` `#FFFFFF` text (UX-10) |
| `controlHover` | `#161616` @ 6% | – | icon button hover |
| `knob` | `#FFFFFF` + 1px `divider` ring | – | slider knob |
| `subtitleBox`, `subtitleOutline`, scrims | unchanged | – | player only |

The light accent is a darker amber than the dark one so white button text and accent
text both pass AA on a light background.

### Typography — Plus Jakarta Sans (bundled, OFL)
Static 400/500/600/700/800 cut from the Google Fonts variable font. Labels are sentence
case: no uppercase micro-labels.

| Token | Size/line | Weight | Use |
|-------|-----------|--------|-----|
| `display` | 32/38 | 800, -0.5 letter-spacing | page titles (Songs, an album name) |
| `displayS` | 24/30 | 800, -0.3 letter-spacing | Now Playing title, dialog titles |
| `titleL` | 22/28 | 700 | section titles ("Continue watching") |
| `title` | 16/22 | 600 | video title in top bar, card titles |
| `body` | 14/20 | 500 | rows, values |
| `bodyStrong` | 14/20 | 700 | selected rows, tile values ("Auto", "English") |
| `caption` | 12/14 | 600 | tile labels ("Subtitles"), column headers |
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
| `menuDwell` | 300ms | rest inside a submenu's safe triangle before the item under the pointer takes over |
| `menuSwitch` | 150ms | rest outside the triangle before another item takes over |
Respect OS "reduce motion": durations → 0, no slides (crossfade).

### Elevation
Panel: shadow `0 12 32 rgba(0,0,0,.5)` + 1px `panelBorder`.

### Sizes (`LumeSizes`)
`minHit 36` · `menuItem 32` · `controlIcon 22` · `sliderTrack 4` · `sliderKnob 14` (ring 2) ·
`seekBar 3` → `seekBarHover 5` · `seekBarHit 20` · `chapterGap 2` · `seekBarMargin 64` ·
`volumeSlider 88` (expanded width) · `focusRing 2` · `scrimHeight 180`.
Extra colors: `controlHover` `#FFFFFF14`, `knob` `#FFFFFF`.

## Layout (`LumeLayout`, D-03)
- Pages start at the sidebar's edge. Gutter 32 on the left and right, 24 on top
  (16 on pages reached with a back arrow, where the arrow takes the header's left edge).
- Nothing is centered and nothing is capped: rows and grids grow with the window.
- Only reading text (lyrics, long help, notes) stops at 680 (`ReadingWidth`), against the left edge.
- Every page header is one row 36 high: back arrow (sub-pages), title in `titleL`, actions on the right
  (`PageHeader`). 16 between the header and the content.

## Sidebar (`LumeSidebar`, D-04)
- `chrome` background with a hairline on its right. 232 wide by default; drag the right edge between
  200 and 320 (saved as `ui.sidebarWidth`).
- Collapses to 64 (icons with tooltips, groups as hairlines) with its toggle or Ctrl+B (⌘B), saved as
  `ui.sidebarCollapsed`. Windows under 1000 start collapsed; the toggle opens it until the app restarts.
- Wordmark at the top. Groups in small capitals: Watch (Recent), Listen (Songs, Albums, Artists),
  Playlists (heading opens all playlists, + makes one, then each playlist). Settings at the foot.
- Rows 34 high. Active row: bold label, `controlHover` fill, accent icon and a 3×18 accent edge bar.
  No other amber in the sidebar. The Music tabs are gone; the sidebar picks the section.

## Toolbar (`LumeLayout.toolbarHeight`, D-05)
- 44 high over every shell page, aligned to the page gutter. Back and Forward arrows (18px icons,
  `textTertiary` when they can't move), then the trail on a detail page: section in `textSecondary`
  (clickable), `›` in `textTertiary`, the page's name in `textPrimary`. No trail on top-level pages.
- Pages under it take 8 on top (`pagePadding`, `subPagePadding`). Detail pages have no back arrow.
- Search button at its right: 240×32, `tile` fill, search icon and "Search" in `textSecondary`,
  "Ctrl K" in `textTertiary`. Opens the command palette.

## Command palette (`LumeCommandPalette`, D-06)
- Dialog at the top, 96 from the window's top, 600 wide at most, 480 tall at most. `panel` fill,
  `panelBorder` hairline, radius `lg`, barrier black at 32%.
- Box: 16/22 · 500, search icon, no border; a divider under it. Group titles in small capitals
  (`caption`, `textTertiary`). Rows 40 high: 16px icon in `textSecondary`, title `body`, subtitle
  `caption` in `textSecondary`, shortcut as key caps (`tile`, `divider` hairline) at the right.
  Selected row: `controlHover` fill with an ↵ hint. No amber.
- Footer: key caps with "to move", "to choose", "to close".

## Settings (`LumeSettings`, D-08)
- Section list 200 wide under the page title: rows as tall as the sidebar's, 16px icon, open section
  with a `tile` fill, `bodyStrong` and the amber edge bar. A `divider` hairline between the panes.
- Section: its name in `titleL`, then rows 16 above and below with a `divider` hairline under each.
  No card, no capitals. Content 680 wide at most, left-aligned.

## Recent (`LumeRecent`, D-11)

- Continue watching: the large card takes three fifths, at most 480 wide, and the rows fill the rest, from 760 of
  content width. Row thumbnails 160 wide, title up to two lines.
- Progress: amber while unfinished, a full `textTertiary` bar once watched.
- Series card: two stacked edges, 2 thick, over the frame (`panelBorder` and `textTertiary`), inset
  16 and 8. Every grid card keeps the same 6 above its frame so rows line up.
- First run: welcome line in `display`, left-aligned in the reading width; drop glow is an amber
  edge with a soft amber fade inward, never a dashed box.

## Album and artist pages (`LumeDetail`, D-10)

- Album page splits from 880 of content width: art column 280 (cover 280 square), a 32 gap, songs fill
  the rest. Title 28 in `titleL`, artist in `title`, facts in `caption`, format in `caption`
  `textTertiary`. Disc headings in `bodyStrong` `textSecondary`, 24 above.
- Artist page: albums shelf of 176 wide cards that scrolls sideways, year as the second line. Songs in
  two columns from 960 of content width, 24 apart, with the album under each title in place of the
  artist.

## Art colour (`LumeArtColour`, D-14)
- Each cached cover gets a palette beside it (`<sha1>.palette`, two hex colours) when the cover is cached, worked out in the cover-art isolate. Covers cached before D-14 get theirs on first read (`artPaletteProvider`).
- **Base**: the colour covering most of the cover. **Vivid**: the most colourful colour it has a fair amount of (2% or more); grey covers keep base.
- Both are eased before use: lightness 0.32 to 0.52, saturation at most 0.62, hue kept. When base is a grey (saturation under 0.15) and vivid is a colour (0.3 or more), the wash takes vivid, so a black cover with an orange stripe washes orange.
- Band and wash are small opaque pictures worked out in Dart and stretched smoothly, not gradient shaders: software GL (llvmpipe) cut tall faint gradients off part way.
- Album and artist pages: a band of base from the top of the page, 420 tall, fading out (34% dark, 22% light). Pages without a cover keep the plain surface.
- Now Playing: vivid from the top left and base from the bottom right over the surface (55% dark, 30% light), fading over 320 ms when the song changes. Replaces the blurred cover.
- Chrome stays neutral and amber stays the one accent, so the mini bar's progress stays amber.
- D-16: a 64 px tile of grey grain at alpha 3 (premultiplied) repeats over the Now Playing wash, so the soft fall across a whole window shows no steps on an 8-bit screen.
- Now Playing layout tokens are in `LumeNowPlaying` (top row 64, song column 30% at 260 to 420, lyric fade 32).

## Songs table (`LumeSongsTable`, D-09)

- Columns: # · Title · Artist · Album · Length. Title takes what is left; Artist 180 and Album 220 by
  default, 120 to 360 by dragging the handle on a column's left edge (saved in `ui.songsTable`).
- On a narrow window Artist and Album shrink together, never under 64, so Title keeps at least 160.
  On a wide one Title grows to 640, then Artist and Album each take 30% of what is left (UX-06).
- Rows 44 high (comfortable) or 32 (compact), picked in View options.
- Over the table (UX-06): amber Play and outlined Shuffle for the whole list, "142 songs · 9 h 12 min"
  in `textSecondary`, and View options (sliders icon) at the right with Date added order and the row
  density.
- Artist is body weight in `textSecondary`, one line, in its own column. The header stays put while the
  list scrolls.

## Right panel (`LumeRightPanel`, D-07)
- Shows on windows 1200 wide and up, between the page and the window's right edge, full height above
  the mini bar. 340 wide by default, 280 to 480 by dragging its left edge (`ui.rightPanelWidth`).
- `chrome` fill with a `divider` hairline on the left, like the sidebar. Header as tall as the
  toolbar: Lyrics and Queue tabs (amber underline on the open one) and a close button. Queue tab:
  Clear at the top right of the list.

## Components

### Floating panel
- Anchored bottom-right, 24px from right edge, 16px above control bar.
- Width 274, max height = 70% of window, scrolls inside.
- Padding 20. Pages slide horizontally (base). Header row on sub-pages:
  back arrow + title (`body` 600) + optional right action (e.g. "Customize", "Reset").
- Closes on: Esc, click outside, gear button again.
- Background `LumeColors.playerGlass` (#0F0F0F at 92%), no border (D-17).

### Tile (2×2 grid on panel home)
- 105×62, radius md, bg `tile`, padding 12.
- Value first in `bodyStrong` `textPrimary`; label under it in `caption` `textSecondary`,
  sentence case. No icon (D-17).
- Hover `tileHover`; click → sub-page.

### Row
- 44h; leading icon 16 (`textSecondary`), label `body`, trailing chevron or control.
- Selected: check icon in `accent`.

### Toggle
- 36×20 pill; on = `accent` with white knob; off = `tile` with `textSecondary` knob.

### Select
- `LumeSelect`: a `tile` field, radius sm, 36 px high, value in `textPrimary`
  and a chevron; it opens a `LumeMenu` with a check by the current value.
- Used for a choice from a longer list: equalizer preset, Default speed. A
  value off the list (the equalizer's "Custom") shows in `textSecondary`.
- A fixed-width field (Output device) keeps its menu to the same width.
  A label that doesn't fit ends in "…" in the field and the menu, and shows
  whole in a tooltip on hover (`FitTooltipText`).

### Segmented control
- Container `tile`, radius sm, padding 3; selected segment `segmentSelected` with `onSegmentSelected` text (ink fill with white text in light mode).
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

### Menu
One component for every context and overflow menu (`LumeMenu`,
`lib/core/widgets/lume_menu.dart`, D-18): the player right-click menu, song
rows, Recent cards, the sort menu, playlist menus and the language list.
- Panel: `panel` bg, 1px `panelBorder`, radius md, padding 4, as wide as its longest item.
- Items 32h: optional 16px icon in `textSecondary`, label `body` in `textPrimary`,
  shortcut and submenu chevron in `textTertiary`. A list of choices shows an
  `accent` check beside the one in use.
- Focus fills the item with `controlHover` (hover moves focus); from the keyboard
  it also gets the 2px accent ring, drawn inside.
- Submenus hold while the pointer heads for them: inside the triangle from the
  pointer to the submenu's near edge, other items don't take over. Resting there
  for `menuDwell` hands over to the item under the pointer; outside the triangle
  another item takes over after `menuSwitch`.
- Keyboard: arrows move, Right opens a submenu, Left and Esc close it, Enter picks.
- In the player the menu is dark in both modes, like the rest of the player.

### Empty and failed states (`EmptyState`, D-17)
- Set on the content's left edge, up to `LumeSizes.emptyWidth` (480) wide, xl above and below.
- Heading `title`, then one specific line in `body` `textSecondary`. No stock icon.
- Actions are text buttons, labels on the text's edge. Only an empty library's first step
  (Add folder) is a filled button; first run puts the Lume mark above the heading.
- Lyrics states use it at the lyrics inset, with Retry as a text button.
- Can't play: on the player's black surface in dark, heading in `display`, the file name,
  one line on why, then Open another file (focused) and Back to Home as text buttons.
- Settings keep a hint line only where the setting needs it to be understood.

### Toast
Bottom-center above the control bar, and above the music mini bar on shell pages (the shell
holds its own messenger for the part above the bar, UX-05). `panel` bg, radius md, max 420w,
auto-dismiss 3s (6s for an Undo), optional action buttons. Undo where a step can be taken back: Clear queue,
Add to playlist (with Open playlist), Remove from playlist.

### Language list row (online subtitles)
Flag (16×12) · language name · right: count `textSecondary` + chevron.
Selected/loaded language: count + `accent` check.

### Album card
Square art radius md, title `body` 600 (1 line), artist `textSecondary` (1 line).
Grid min width 168.

### Track row
44h: # / play-on-hover · title + artist · album · duration `mono`. Playing row title in `accent`, with a sound icon for the number; while paused the number itself is in `accent` (no pause icon, which would read as a button).

### Mini bar (music)
72h bottom bar: art 48 · title/artist · shuffle ⏮ ⏯ ⏭ repeat · seek · volume · equalizer · lyrics ·
queue · close (×, only while paused). Shuffle, repeat and the equalizer are accent while on;
repeat-one shows the repeat icon with a 1 (UX-02).
- Close (UX-15) takes the paused song and its queue away, with an Undo toast. It never shows while
  music plays, so a click can't stop it. Between 640 and 900 it takes Lyrics' place.
- 1100 and wider: times beside the seek bar, the volume slider stays open, song column 240.
- Narrower than 1100: no times, the volume slider opens on hover, song column 180.
- Narrower than 900: no equalizer, shuffle or repeat.
- Narrower than 640: no seek bar or volume; a 2px accent progress line along the top, and
  the song column takes the free space.
- Narrower than 420: Previous and Lyrics go too.
- Toolbar Search shows its icon alone in windows under 560.

## Icons (D-13)
- Every icon comes from `LumeIcons` (`lib/core/theme/lume_icons.dart`); pages never name a glyph set.
- Interface icons: Phosphor Regular (MIT), fonts bundled in `assets/fonts`. The active sidebar row
  uses Phosphor Fill. Sizes 16, 18, 20 and 24.
- Lume's own transport glyphs, `LumeGlyphs.ttf` (made by `lume/plans/tools/lume_glyphs.py` on
  Phosphor's 256 grid): play (soft triangle), pause (two round bars), next, previous, and
  back/forward 10 s (an open ring with the number inside). Filled, so they read at a glance next
  to the outlined interface icons.
- Lyrics are a plain microphone (UX-02; the stage microphone is Artists), the equalizer is Phosphor's equalizer, the queue is a playlist.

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
  titles wrap or truncate cleanly in rows, the mini bar and Now Playing. D-15 replaced
  the disc with drawn covers, below.
- **Mark:** see "Mark and wordmark" below (D-12 replaced the lens mark).

## Drawn covers (`LumeDrawnArt`, D-15)
- **Albums and songs with no picture:** the album title in Plus Jakarta Sans ExtraBold at the
  foot (15% of the side, up to 3 lines), the artist at the top (7.5%, SemiBold, 75% ink) and the
  Beam glyph top right (12%), all inset 9%, in ink `#F2EFE6`. Painted, not laid out as text.
- **Pigments:** twelve dark muted colours, one per album by a hash of album and artist, so a run of
  "Tape Archive" albums is varied: moss `#3F5B4B`, plum `#5A3D52`, slate `#2F4A5E`, umber
  `#6B4A2E`, olive `#4B4F2A`, oxblood `#5C3434`, teal `#2E5355`, dusk `#46406A`, ochre `#6A5530`,
  graphite `#3C4650`, walnut `#5B4636`, aubergine `#4A3A5C`. The ink passes 4.5:1 on each.
- **Small (under 96):** the title's first letter, centred. **Unknown album:** the Beam glyph at
  45% ink on `#3A3936`.
- **Artists:** a collage of their album covers (up to four distinct, steady order): one fills the
  circle, two side by side, three as one plus two stacked, four as 2x2. With none, initials on
  their pigment; unknown artist, a person icon.
- **Playlists:** the page header shows a mosaic of the first four different album covers, in
  playlist order; an empty playlist gets a drawn cover of its name.

## Mark and wordmark (D-12)
- **Mark, Beam:** a lamp slot (rounded bar, 14×52 in a 100 box, radius 7) throwing a beam that
  widens to the right and fades from 78% to nothing, with a play notch cut out of the beam.
  Light is the theme accent; the notch shows whatever is under the mark. Drawn by `LumeMark` from
  `LumeMarkGeometry`; `assets/branding/lume-mark.svg` (on its tile) and `lume-mark-glyph.svg`
  carry the same shapes, and a test keeps them in step.
- **Wordmark:** the slot is the "l", then "ume" in Plus Jakarta Sans Bold, with the beam's light
  (22%, fading out) across the word. `LumeWordmark` in the open sidebar; `lume-wordmark.svg`
  (light backgrounds) and `lume-wordmark-dark.svg` hold it as outlines.
- **Where:** wordmark at the top of the open sidebar, the mark alone (30) in the collapsed one,
  empty states. Amber here is the brand, not a state. Drawn covers carry it in their ink.

## App icon
`assets/branding/lume-mark.svg`: the Beam mark in amber `#F2A541` on a dark rounded tile
(radius 22 of 100, `#252320` to `#0E0D0C` top to bottom). No text. P9-01 exports 16–1024 px,
.ico and .icns from it. At 16 px the notch still reads; nothing smaller is needed.
`tools/make_icons.py` does the export: `assets/branding/icons/lume-<16–1024>.png` (Linux),
`windows/runner/resources/app_icon.ico` (16–256), the macOS AppIcon set and
`assets/branding/lume.icns`. macOS icons use Apple's grid (tile 824 of 1024, clear margin);
Windows and Linux fill the square. Each size is drawn from the SVG, not scaled down. The Linux
window takes `data/lume.png` from the bundle, or the installed theme icon
`io.github.xdashio.lume`; `linux/packaging/io.github.xdashio.lume.desktop` carries the name,
icon and file types.

## Platform notes
- **Linux title bar:** GTK dark theme preference is set in `linux/runner/my_application.cc`
  via `gtk-application-prefer-dark-theme = TRUE`. P8-07 replaces this hard-coded
  preference so the title bar follows `ui.themeMode` (ADR 0005).
- **Windows/macOS title bars:** Need equivalent dark-mode handling (tracked for v1).
  On Windows, use `window_manager` with `WindowManager.setTitleBarStyle(TitleBarStyle.hidden)`
  + custom title bar, or DWM API for dark mode. On macOS, use `NSWindow.appearance`
  with `NSAppearanceNameDarkAqua` or SwiftUI hosting for native title bar.
