import 'package:flutter/widgets.dart';

/// Design tokens — the single source of truth (docs/06-DESIGN-SPEC.md).
///
/// Nothing in the app may hard-code a color, type style, spacing value,
/// radius, motion duration or shadow: everything comes from these classes.
/// Colors here are the dark values. Widgets read colors through
/// `context.lume` (`LumePalette` in palette.dart), which also has the light
/// values (P8-07, ADR 0005). Use [LumeColors] directly only for the
/// player-only tokens (`bg`, subtitle and scrim colors) that never change.

/// Color tokens (docs/06 — Color).
abstract final class LumeColors {
  /// Video background.
  static const bg = Color(0xFF000000);

  /// App background (library, home).
  static const surface = Color(0xFF131313);

  /// Sidebar and play bar: one shared colour, a step darker than [surface].
  static const chrome = Color(0xFF0D0D0D);

  /// Behind a dialog, in dark and light: black @ 60%, so the page drops
  /// back and the dialog reads as the one thing to answer (UX-09).
  static const dialogScrim = Color(0x99000000);

  /// Floating panel, menus — `#1B1B1B` @ 96%.
  static const panel = Color(0xF51B1B1B);

  /// 1px panel border — `#FFFFFF` @ 8%.
  static const panelBorder = Color(0x14FFFFFF);

  /// The player's floating panel: a darker glass with no border (D-17),
  /// `#0F0F0F` @ 92%, so it reads as part of the dark player, not a card.
  static const playerGlass = Color(0xEB0F0F0F);

  /// Panel tiles, inputs.
  static const tile = Color(0xFF1F1F1F);

  /// Tile hover.
  static const tileHover = Color(0xFF282828);

  /// Dividers — `#FFFFFF` @ 8%.
  static const divider = Color(0x14FFFFFF);

  /// Primary text.
  static const textPrimary = Color(0xFFEDEDEA);

  /// Labels, captions.
  static const textSecondary = Color(0xFFA3A39D);

  /// Min/max slider labels, column headings, quiet numbers. Kept at 4.5:1
  /// on `panel` and `surface` (docs/06 — Accessibility).
  static const textTertiary = Color(0xFF93938D);

  /// Lamp amber. Only for what is playing or active: the Play button, seek
  /// and volume fill, the active nav item, the now-playing row, the active
  /// tab underline, toggles that are on.
  static const accent = Color(0xFFF2A541);

  /// Accent hover.
  static const accentHover = Color(0xFFF5B661);

  /// Text and icons on [accent] — near-black, 9:1 on the amber.
  static const onAccent = Color(0xFF1A1205);

  /// Selected row background: a neutral surface shift, not an accent tint
  /// (`#FFFFFF` @ 7%). Selection also gets a heavier weight.
  static const accentMuted = Color(0x12FFFFFF);

  /// Seek bar track — `#FFFFFF` @ 25%.
  static const progressTrack = Color(0x40FFFFFF);

  /// Buffered range — `#FFFFFF` @ 45%.
  static const progressBuffered = Color(0x73FFFFFF);

  /// Success state.
  static const success = Color(0xFF4CC38A);

  /// Warning state.
  static const warning = Color(0xFFE8C547);

  /// Danger / error state.
  static const danger = Color(0xFFF07067);

  /// Selected segment in a segmented control (docs/06 — Segmented control).
  static const segmentSelected = Color(0xFF333333);

  /// Hover circle behind control bar icons — `#FFFFFF14` (docs/06).
  static const controlHover = Color(0x14FFFFFF);

  /// Slider knob and seek bar knob.
  static const knob = Color(0xFFFFFFFF);

  /// Box behind subtitle text.
  static const subtitleBox = Color(0xB3000000);

  /// Outline drawn around subtitle text (Subtitle style page).
  static const subtitleOutline = Color(0xFF000000);

  /// Scrim behind the top bar — `#000` 80%→45%→0%, so the back arrow and
  /// title read on a bright picture (UX-03).
  static const scrimTop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xCC000000), Color(0x73000000), Color(0x00000000)],
    stops: [0, 0.45, 1],
  );

  /// Over the last frame behind the end screen (UX-03).
  static const endScreenScrim = Color(0xB3000000);

  /// Scrim behind the bottom of the video controls — `#000` 0%→70%.
  static const scrimBottom = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0xB3000000)],
  );
}

/// Typography tokens — Plus Jakarta Sans (bundled, OFL). See docs/06 —
/// Typography. Labels are sentence case; no uppercase micro-labels.
abstract final class LumeType {
  /// Font family bundled in `assets/fonts` (weights 400/500/600/700/800).
  static const fontFamily = 'Plus Jakarta Sans';

  /// 32/38 · 800, -0.5 letter-spacing — page titles (Songs, an album name).
  static const display = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
  );

  /// How far a comma or full stop is pulled towards the letter before it
  /// in heavy headings, in ems (UX-14). Plus Jakarta Sans ExtraBold gives
  /// punctuation wide side bearings that read as a space at 32 px.
  static const punctuationTuck = -0.07;

  /// 24/30 · 800, -0.3 letter-spacing — Now Playing title, dialog titles.
  static const displayS = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.3,
  );

  /// 30/38 · 700, -0.4 letter-spacing — lyric lines on the Now Playing
  /// stage (D-16). The right panel keeps [titleL].
  static const lyric = TextStyle(
    fontFamily: fontFamily,
    fontSize: 30,
    height: 38 / 30,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  /// 22/28 · 700 — section titles ("Continue watching").
  static const titleL = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w700,
  );

  /// 16/22 · 600 — video title in top bar, card titles.
  static const title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w600,
  );

  /// 14/20 · 500 — rows, values.
  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
  );

  /// 14/20 · 700 — selected rows, tile values ("Auto", "English").
  static const bodyStrong = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w700,
  );

  /// 12/14 · 600 — tile labels, column headers, metadata. Sentence case.
  static const caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 14 / 12,
    fontWeight: FontWeight.w600,
  );

  /// 13/18 · 500, tabular figures — time "20:32 / 2:36:31", offsets.
  static const mono = TextStyle(
    fontFamily: fontFamily,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
    fontFeatures: [FontFeature.tabularFigures()],
  );
}

/// Spacing scale (4pt). See docs/06 — Spacing.
abstract final class LumeSpacing {
  /// 4pt — icon gaps.
  static const xs = 4.0;

  /// 8pt — tight padding.
  static const sm = 8.0;

  /// 12pt — default padding.
  static const md = 12.0;

  /// 16pt — screen margins.
  static const lg = 16.0;

  /// 20pt — panel padding.
  static const xl = 20.0;

  /// 24pt — section gaps.
  static const xxl = 24.0;

  /// 32pt — large section gaps.
  static const xxxl = 32.0;
}

/// Corner radii. See docs/06 — Radius.
abstract final class LumeRadius {
  /// Chips, inputs.
  static const sm = 6.0;

  /// Tiles.
  static const md = 10.0;

  /// Panel.
  static const lg = 16.0;

  /// Toggles, sliders.
  static const pill = 999.0;
}

/// How see-through a control is in a given state.
abstract final class LumeOpacity {
  /// Controls that still work but have no effect yet, like the equalizer's
  /// sliders while it is off (UX-10).
  static const off = 0.45;

  /// Buttons that can't be pressed right now, like Back with nothing
  /// behind it (UX-14): faint enough to read as unavailable in light mode.
  static const disabled = 0.3;
}

/// Motion tokens. See docs/06 — Motion.
///
/// Durations become 0 when the OS "reduce motion" setting is on; use
/// [durationOf] instead of the raw values in animated widgets.
abstract final class LumeMotion {
  /// Hover, press.
  static const fast = Duration(milliseconds: 120);

  /// Panel page slide, fade controls.
  static const base = Duration(milliseconds: 200);

  /// Now Playing open.
  static const slow = Duration(milliseconds: 320);

  /// How long a toast stays before it dismisses (docs/06 — Toast).
  static const toast = Duration(seconds: 3);

  /// How long a toast with a button (Undo, Open) stays, so there is time
  /// to reach the button (UX-05).
  static const toastWithAction = Duration(seconds: 6);

  /// How long the pointer may rest inside a submenu's safe triangle
  /// before the item under it takes over (docs/06 — Menu).
  static const menuDwell = Duration(milliseconds: 300);

  /// How long the pointer must rest on another item, outside the safe
  /// triangle, before an open submenu gives way to it (docs/06 — Menu).
  static const menuSwitch = Duration(milliseconds: 150);

  /// Pause after the last key before a search box looks (UX-09).
  static const searchDebounce = Duration(milliseconds: 200);

  /// How long the player's on-screen note stays (docs/08).
  static const osd = Duration(seconds: 1);

  /// Curve for [fast].
  static const fastCurve = Curves.easeOut;

  /// Curve for [base] and [slow].
  static const baseCurve = Curves.easeOutCubic;

  /// [duration], or zero when the user asked for reduced motion.
  static Duration durationOf(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// Component sizes. See docs/06 — Principles, Slider, Seek bar, Control bar.
abstract final class LumeSizes {
  /// Minimum hit area for any control (36×36).
  static const minHit = 36.0;

  /// Width of the 0 dB mark across an equalizer band slider.
  static const eqZeroTick = 14.0;

  /// Width of the Albums order menu (UX-06).
  static const albumSortSelect = 160.0;

  /// Width of a `LumeSelect` in a settings row.
  static const settingsSelect = 120.0;

  /// Settings → Audio & music: the output device field, wide enough for
  /// names like "Built-in Audio Analog Stereo" (UX-11).
  static const settingsOutputSelect = 300.0;

  /// The keyboard shortcuts list and its keys column (UX-11).
  static const shortcutsDialogWidth = 520.0;
  static const shortcutsKeyColumn = 170.0;

  /// Settings → Subtitles: the dark picture the look preview draws on.
  static const subtitlePreviewHeight = 200.0;

  /// The value at the end of a Settings slider, like "100%".
  static const settingsValue = 56.0;

  /// Subtitle colour swatches in Settings.
  static const subtitleSwatch = 24.0;

  /// Label column of the subtitle look sliders (fits "Background opacity").
  static const subtitleLookLabel = 168.0;

  /// Chevron at the end of a `LumeSelect` field.
  static const selectChevron = 16.0;

  /// Height of a menu item (docs/06 — Menu).
  static const menuItem = 32.0;

  /// Height of the music mini bar (docs/06 — Mini bar).
  static const miniBar = 72.0;

  /// Width of the mini bar's song title column.
  static const miniBarInfo = 240.0;

  /// Below this bar width the mini bar drops its equalizer, shuffle and
  /// repeat buttons.
  static const miniBarFull = 900.0;

  /// Below this the seek bar and volume give way to a thin progress line
  /// along the top, and the song column takes what is left.
  static const miniBarMedium = 640.0;

  /// Below this only the song, Play and Next stay, with the queue.
  static const miniBarTight = 420.0;

  /// From this bar width the volume slider stays open, the times show
  /// beside the seek bar and the song column is [miniBarInfo] wide; below
  /// it the column is [miniBarInfoCompact], to leave the seek bar room
  /// beside shuffle and repeat (UX-02).
  static const miniBarWide = 1100.0;

  /// Song column width between [miniBarMedium] and [miniBarWide].
  static const miniBarInfoCompact = 180.0;

  /// Height of the narrow mini bar's progress line.
  static const miniBarProgress = 2.0;

  /// Control bar and top bar icons.
  static const controlIcon = 22.0;

  /// Scrim height behind the top bar and the control bar.
  static const scrimHeight = 180.0;

  /// Widest the end screen's text and buttons run (UX-03).
  static const endScreenWidth = 560.0;

  /// Space under subtitles with the controls hidden.
  static const subtitleBottom = 48.0;

  /// Space under subtitles while the control bar shows, so they sit above
  /// the seek bar and buttons.
  static const subtitleAboveControls = 112.0;

  /// Subtitle text size as a share of the player's height, and its limits.
  static const subtitleFontRatio = 0.042;
  static const subtitleFontMin = 16.0;
  static const subtitleFontMax = 44.0;

  /// Slider track thickness.
  static const sliderTrack = 4.0;

  /// Slider knob diameter.
  static const sliderKnob = 14.0;

  /// Accent ring around the slider knob.
  static const sliderKnobRing = 2.0;

  /// Width of the volume slider once it expands on hover.
  static const volumeSlider = 88.0;

  /// Seek bar track at rest.
  static const seekBar = 3.0;

  /// Seek bar track while hovered or dragged.
  static const seekBarHover = 5.0;

  /// Height of the seek bar's hit area.
  static const seekBarHit = 20.0;

  /// Gap cut into the seek bar at each chapter start.
  static const chapterGap = 2.0;

  /// Total horizontal margin around the seek bar (32 each side).
  static const seekBarMargin = 64.0;

  /// Focus ring width (docs/06 — Accessibility).
  static const focusRing = 2.0;

  /// Most a toast grows to (docs/06 — Toast).
  static const toastMaxWidth = 420.0;

  /// Icon in the Home drop zone.
  static const dropZoneIcon = 40.0;

  /// Border of the Home drop zone.
  static const dropZoneBorder = 1.5;

  /// Height of the progress bar on a Recent card's thumbnail.
  static const recentProgress = 3.0;

  /// Width thumbnails are decoded at.
  static const recentThumbnailDecode = 560;

  /// Most a Recent card's text block takes under the thumbnail.
  static const recentCardText = 56.0;

  /// Distance of the player's on-screen note from the top, below the top bar.
  static const osdTop = 72.0;

  /// Height of the player's control bar: seek bar hit area, gap, buttons
  /// and bottom padding.
  static const controlBar = 76.0;

  /// Floating panel width (docs/06 — Floating panel).
  static const panelWidth = 274.0;

  /// Floating panel distance from the window's right edge.
  static const panelRight = 24.0;

  /// Floating panel gap above the control bar.
  static const panelAboveControls = 16.0;

  /// Most of the window height the floating panel takes; it scrolls inside.
  static const panelMaxHeightFraction = 0.7;

  /// Panel row height.
  static const panelRow = 44.0;

  /// Panel row leading icon.
  static const panelRowIcon = 16.0;

  /// Panel tile (2×2 grid on the panel home).
  static const tileWidth = 105.0;
  static const tileHeight = 62.0;

  /// Panel tile icon beside its label.
  static const tileIcon = 12.0;

  /// Toggle pill.
  static const toggleWidth = 36.0;
  static const toggleHeight = 20.0;

  /// Toggle knob inset from the pill's edge.
  static const toggleInset = 3.0;

  /// Segmented control container padding.
  static const segmentPadding = 3.0;

  /// Segmented control segment height.
  static const segmentHeight = 28.0;

  /// Music track row (docs/06 — Track row).
  static const trackRow = 44.0;

  /// Track row number / play column.
  static const trackNumber = 40.0;

  /// Track row duration column.
  static const trackDuration = 64.0;

  /// Narrowest album or artist card in a grid (docs/06 — Album card).
  static const albumCardMin = 168.0;

  /// Height of the title and artist lines under an album card.
  static const albumCardText = 52.0;

  /// Art on album and artist pages.
  static const detailArt = 200.0;

  /// Width of the scan status in the Music header.
  static const musicSearchWidth = 280.0;

  /// Widest the chip that follows dragged songs gets (UX-09b).
  static const dragChipWidth = 240.0;

  /// Songs an empty playlist's finder shows at most (UX-09).
  static const finderResults = 8;

  /// A song's cover in the playlist finder.
  static const finderCover = 32.0;
  static const scanStatusWidth = 220.0;

  /// Widest an empty or failed state's text runs (D-17).
  static const emptyWidth = 480.0;

  /// The Lume mark on first-run empty states (Home, Music).
  static const emptyMark = 64.0;
}

/// Elevation. See docs/06 — Elevation.
abstract final class LumeElevation {
  /// Floating panel: `0 12 32 rgba(0,0,0,.5)` + 1px [LumeColors.panelBorder].
  static const panel = [
    BoxShadow(color: Color(0x80000000), offset: Offset(0, 12), blurRadius: 32),
  ];
}

/// Page layout (docs/06 — Layout, D-03): every library page starts at the
/// sidebar's edge with the same gutter and grows with the window. Only
/// reading text has a width limit.
abstract final class LumeLayout {
  /// Space between the sidebar and a page, and on the page's right.
  static const gutter = LumeSpacing.xxxl;

  /// Height of the Back/Forward toolbar over every page (D-05).
  static const toolbarHeight = 44.0;

  /// Space around a top-level page (Home, Music, Settings), under the
  /// toolbar.
  static const pagePadding = EdgeInsets.fromLTRB(
    gutter,
    LumeSpacing.sm,
    gutter,
    0,
  );

  /// Space around a detail page (Queue, album, artist, playlist). The
  /// toolbar's trail names where it sits, so it needs no back arrow.
  static const subPagePadding = EdgeInsets.fromLTRB(
    gutter,
    LumeSpacing.sm,
    gutter,
    0,
  );

  /// Widest a block of reading text grows (lyrics, help, long notes).
  static const readingMaxWidth = 680.0;

  /// Height of every page header row (title + actions).
  static const headerHeight = LumeSizes.minHit;

  /// Gap between a page header and the content under it.
  static const headerGap = LumeSpacing.lg;
}

/// The command palette (docs/06 — Command palette, D-06).
abstract final class LumeCommandPalette {
  /// Widest the palette grows, and its tallest.
  static const width = 600.0;
  static const maxHeight = 480.0;

  /// Space between the window's top and the palette.
  static const topInset = 96.0;

  /// Height of a result row.
  static const row = 40.0;

  /// Width of the search button in the toolbar.
  static const buttonWidth = 240.0;

  /// Windows narrower than this show Search as its icon alone.
  static const compactBelow = 560.0;
}

/// The Recent page (docs/06 — Recent, D-11).
abstract final class LumeRecent {
  /// Narrowest a Continue watching card gets (V-03): the row shows as
  /// many cards as fit at this width or wider, all the same size.
  static const continueMinCard = 200.0;

  /// Gap between Continue watching cards.
  static const continueGap = 16.0;

  /// Behind the time left on a thumbnail, readable over any frame.
  static const chipScrim = Color(0xC0000000);

  /// Text on the time-left chip.
  static const chipText = Color(0xFFFFFFFF);

  /// The play button shown over a hovered thumbnail.
  static const hoverPlay = 44.0;
}

/// The video library grids: Movies, Other videos and Shows (V-07).
abstract final class LumeLibrary {
  /// Narrowest a grid card gets; the grid fits as many as it can.
  static const cardMinWidth = 184.0;

  /// Gap between cards, both ways.
  static const gridGap = 16.0;

  /// Room under the frame for the title and its caption.
  static const captionHeight = 48.0;

  /// The drawn poster's title, as a share of the card's width.
  static const posterTitle = 0.085;

  /// The Lume mark in a drawn poster's corner.
  static const posterMark = 20.0;

  /// A show's picture at the top of its page (V-08).
  static const showArtWidth = 320.0;

  /// The episode number column on a show's page.
  static const episodeNumberWidth = 32.0;

  /// An episode's frame on a show's page.
  static const episodeThumbWidth = 128.0;
}

/// History on Recent (V-04): a dense list with columns that drop out on
/// a narrow window.
abstract final class LumeHistory {
  /// A row's thumbnail.
  static const thumbWidth = 80.0;

  /// Space left and right inside a row.
  static const rowPadding = 8.0;

  /// The progress column: bar and percent, or Watched.
  static const progressWidth = 150.0;

  /// The progress bar inside it.
  static const barWidth = 88.0;
  static const barHeight = 4.0;

  /// The Last watched column.
  static const lastWatchedWidth = 120.0;

  /// The Length column.
  static const lengthWidth = 96.0;

  /// Play and ⋯, shown on hover.
  static const actionsWidth = 80.0;

  /// List width from which Last watched shows.
  static const lastWatchedFrom = 560.0;

  /// List width from which Length shows.
  static const lengthFrom = 680.0;

  /// The search box.
  static const searchWidth = 240.0;

  /// Label column in the File details dialog (V-05).
  static const detailsLabelWidth = 120.0;
}

/// Album and artist pages (docs/06 — Album and artist pages, D-10).
abstract final class LumeDetail {
  /// The album page's art column: the cover and everything about the
  /// album, held still while the songs scroll.
  static const artColumn = 280.0;

  /// Content width from which the album page splits into art and songs;
  /// narrower, the art sits above them.
  static const splitFrom = 880.0;

  /// Gap between the art column and the songs.
  static const columnGap = LumeSpacing.xxxl;

  /// Width of an album on the artist page's shelf.
  static const shelfCard = 176.0;

  /// Content width from which the artist page sets songs in two columns.
  static const twoColumnsFrom = 960.0;

  /// Most songs in the artist page's Most played group, set in one
  /// column so the list reads as a ranking (UX-08).
  static const mostPlayed = 5;

  /// Space above an album or artist page's header, clear of the toolbar,
  /// so the cover doesn't sit against it (UX-08).
  static const headerTop = LumeSpacing.xxl;

  /// Space above each section heading on an artist page (UX-08).
  static const sectionGap = LumeSpacing.xxxl;

  /// Below this window height the artist hero is shorter, so the shelf
  /// starts above the fold on a 768 px screen (UX-08).
  static const compactBelowHeight = 800.0;

  /// The artist's art on that shorter hero.
  static const compactArt = 144.0;
}

/// Colour from album covers (docs/06 — Art colour, D-14). Only art-driven
/// surfaces take it; chrome stays neutral and amber stays the one accent.
abstract final class LumeArtColour {
  /// Height of the band of cover colour behind an album or artist header,
  /// from the top of the page.
  static const bandHeight = 420.0;

  /// Strength of that band at the top of the page, in dark and light.
  static const bandDark = 0.34;
  static const bandLight = 0.22;

  /// Share of the band, from its top, over which the colour rises out of
  /// the surface, so there is no hard line under the toolbar (UX-08).
  static const bandRise = 0.12;

  /// Strength of the Now Playing background wash, in dark and light.
  static const washDark = 0.55;
  static const washLight = 0.30;

  /// How long a colour change fades when the song changes.
  static const fade = LumeMotion.slow;

  /// Fine grain laid over the Now Playing wash so a wide, soft fall of
  /// colour shows no steps (D-16): tile size in pixels and its alpha
  /// out of 255.
  static const grainTile = 64;
  static const grainAlpha = 3;
}

/// Now Playing layout (docs/07 — Now Playing, D-16): the song on the left
/// third, lyrics or queue as the main stage on the right.
abstract final class LumeNowPlaying {
  /// Height of the top row: close and "Now playing" on the left, the tabs
  /// over the stage.
  static const topBar = 64.0;

  /// The song column's share of the width, and its bounds.
  static const songShare = 0.3;
  static const songMin = 260.0;
  static const songMax = 420.0;

  /// Widest the lyrics and queue stage grows (UX-07): about 720 px of
  /// rows plus the inset, so a 1920 window doesn't stretch them.
  static const stageMax = 760.0;

  /// How far lines fade as they scroll up under the tabs.
  static const fade = 32.0;

  /// Room the title, seek, controls and volume need under the cover.
  static const underArt = 300.0;

  /// Smallest cover before the song column scrolls instead.
  static const artMin = 160.0;

  /// Cover size in a narrow window when it sits beside the song.
  static const narrowArt = 200.0;

  /// From this width a narrow window sets the cover beside the song;
  /// below it the cover sits above.
  static const sideBySide = 600.0;
}

/// Covers Lume draws when there is no picture (docs/06 — Drawn covers,
/// D-15): the title set in type on one of twelve muted pigments.
abstract final class LumeDrawnArt {
  /// The pigments, picked by a hash of album and artist. Dark and muted,
  /// so real covers stand out beside them and the ink reads on all.
  static const pigments = <Color>[
    Color(0xFF3F5B4B), // moss
    Color(0xFF5A3D52), // plum
    Color(0xFF2F4A5E), // slate
    Color(0xFF6B4A2E), // umber
    Color(0xFF4B4F2A), // olive
    Color(0xFF5C3434), // oxblood
    Color(0xFF2E5355), // teal
    Color(0xFF46406A), // dusk
    Color(0xFF6A5530), // ochre
    Color(0xFF3C4650), // graphite
    Color(0xFF5B4636), // walnut
    Color(0xFF4A3A5C), // aubergine
  ];

  /// The pigment for unknown albums and artists: quiet, not colourful.
  static const unknown = Color(0xFF3A3936);

  /// The type and mark on a pigment.
  static const ink = Color(0xFFF2EFE6);

  /// Size from which a drawn cover sets its title and artist; smaller ones
  /// show the title's first letter.
  static const fullFrom = 96.0;

  /// Space around the type, as a share of the cover's side.
  static const inset = 0.09;

  /// Title size, as a share of the cover's side.
  static const title = 0.15;

  /// Smallest a long title shrinks to, as a share of [title], before it
  /// ends with an ellipsis (UX-08).
  static const titleSmallest = 0.6;

  /// Artist size, as a share of the cover's side.
  static const artist = 0.075;

  /// The mark's size, as a share of the cover's side.
  static const mark = 0.12;
}

/// The Songs table (D-09).
abstract final class LumeSongsTable {
  /// Artist and Album column widths by default.
  static const artistWidth = 180.0;
  static const albumWidth = 220.0;

  /// Narrowest and widest a column's edge allows.
  static const minColumn = 120.0;
  static const maxColumn = 360.0;

  /// Row heights: comfortable (the track row) and compact.
  static const rowComfortable = LumeSizes.trackRow;
  static const rowCompact = 32.0;

  /// The grab area on a column's edge.
  static const resizeHandle = 8.0;

  /// Title keeps at least this much on a narrow window; Artist and Album
  /// shrink for it, to no less than [minFitted].
  static const minTitle = 160.0;
  static const minFitted = 64.0;

  /// On a wide window Title takes the room up to this; past it Artist and
  /// Album share the rest with Title, [extraShare] each (UX-06), so they
  /// stop cutting off at 1920.
  static const titleComfort = 640.0;
  static const extraShare = 0.3;
}

/// Settings in two panes (D-08).
abstract final class LumeSettings {
  /// The section list on the left.
  static const listWidth = 200.0;

  /// Widest the open section grows.
  static const contentMaxWidth = 680.0;
}

/// The right panel (D-07): lyrics and the queue beside the page on wide
/// windows.
abstract final class LumeRightPanel {
  /// Width by default.
  static const width = 340.0;

  /// Narrowest and widest the resize edge allows.
  static const minWidth = 280.0;
  static const maxWidth = 480.0;

  /// Windows at least this wide show the panel; narrower ones keep the
  /// Now Playing overlay and the queue page.
  static const showFrom = 1200.0;
}

/// The sidebar (docs/06 — Sidebar, D-04).
abstract final class LumeSidebar {
  /// Width when open, by default.
  static const width = 232.0;

  /// Narrowest and widest the resize edge allows.
  static const minWidth = 200.0;
  static const maxWidth = 320.0;

  /// Width when collapsed to icons.
  static const collapsedWidth = 64.0;

  /// Windows narrower than this show the sidebar collapsed.
  static const autoCollapseBelow = 1000.0;

  /// Height of a navigation row.
  static const item = 34.0;

  /// The active item's edge bar.
  static const edgeBarWidth = 3.0;
  static const edgeBarHeight = 18.0;

  /// How far a group heading's button (Playlists +) is lifted to sit on
  /// the middle of the heading's capitals.
  static const headingActionLift = 2.0;

  /// The grab area of the resize edge.
  static const resizeHandle = 6.0;

  /// Small cover beside a playlist's name.
  static const playlistArt = 20.0;
}
