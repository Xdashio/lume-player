import 'package:flutter/widgets.dart';

/// Design tokens — the single source of truth (docs/06-DESIGN-SPEC.md).
///
/// Nothing in the app may hard-code a color, type style, spacing value,
/// radius, motion duration or shadow: everything comes from these classes.
/// Dark theme only in v1.

/// Color tokens (docs/06 — Color).
abstract final class LumeColors {
  /// Video background.
  static const bg = Color(0xFF000000);

  /// App background (library, home).
  static const surface = Color(0xFF0E0F14);

  /// Floating panel, menus — `#16171F` @ 96%.
  static const panel = Color(0xF516171F);

  /// 1px panel border — `#FFFFFF` @ 8%.
  static const panelBorder = Color(0x14FFFFFF);

  /// Panel tiles, inputs.
  static const tile = Color(0xFF20222C);

  /// Tile hover.
  static const tileHover = Color(0xFF2A2C38);

  /// Dividers — `#FFFFFF` @ 8%.
  static const divider = Color(0x14FFFFFF);

  /// Primary text.
  static const textPrimary = Color(0xFFF2F3F7);

  /// Labels, captions.
  static const textSecondary = Color(0xFF9EA1AE);

  /// Min/max slider labels.
  static const textTertiary = Color(0xFF6B6E7B);

  /// Accent — toggles, slider fill, selected, primary button.
  static const accent = Color(0xFF6E73D6);

  /// Accent hover.
  static const accentHover = Color(0xFF7F84E2);

  /// Selected row background — `#6E73D6` @ 20%.
  static const accentMuted = Color(0x336E73D6);

  /// Seek bar track — `#FFFFFF` @ 25%.
  static const progressTrack = Color(0x40FFFFFF);

  /// Buffered range — `#FFFFFF` @ 45%.
  static const progressBuffered = Color(0x73FFFFFF);

  /// Success state.
  static const success = Color(0xFF4CC38A);

  /// Warning state.
  static const warning = Color(0xFFF2B84B);

  /// Danger / error state.
  static const danger = Color(0xFFE5484D);

  /// Selected segment in a segmented control (docs/06 — Segmented control).
  static const segmentSelected = Color(0xFF3A3C48);

  /// Hover circle behind control bar icons — `#FFFFFF14` (docs/06).
  static const controlHover = Color(0x14FFFFFF);

  /// Slider knob and seek bar knob.
  static const knob = Color(0xFFFFFFFF);

  /// Box behind subtitle text.
  static const subtitleBox = Color(0xB3000000);

  /// Outline drawn around subtitle text (Subtitle style page).
  static const subtitleOutline = Color(0xFF000000);

  /// Scrim behind the top of the video controls — `#000` 0%→70%.
  static const scrimTop = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xB3000000), Color(0x00000000)],
  );

  /// Scrim behind the bottom of the video controls — `#000` 0%→70%.
  static const scrimBottom = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x00000000), Color(0xB3000000)],
  );
}

/// Typography tokens — Inter (bundled, OFL). See docs/06 — Typography.
abstract final class LumeType {
  /// Font family bundled in `assets/fonts` (weights 400/500/600/700).
  static const fontFamily = 'Inter';

  /// 22/28 · 600 — Now Playing title.
  static const titleL = TextStyle(
    fontFamily: fontFamily,
    fontSize: 22,
    height: 28 / 22,
    fontWeight: FontWeight.w600,
  );

  /// 16/22 · 500 — video title in top bar.
  static const title = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 22 / 16,
    fontWeight: FontWeight.w500,
  );

  /// 14/20 · 500 — rows, values.
  static const body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
  );

  /// 15/20 · 600 — tile values ("Auto", "English").
  static const bodyStrong = TextStyle(
    fontFamily: fontFamily,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w600,
  );

  /// 11/14 · 600, +0.6 letter-spacing — tile labels (rendered UPPERCASE).
  static const caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 11,
    height: 14 / 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.6,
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

  /// Height of the music mini bar (docs/06 — Mini bar).
  static const miniBar = 72.0;

  /// Width of the mini bar's song title column.
  static const miniBarInfo = 240.0;

  /// Control bar and top bar icons.
  static const controlIcon = 22.0;

  /// Scrim height behind the top bar and the control bar.
  static const scrimHeight = 180.0;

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

  /// Home drop zone (docs/07 — Home empty state).
  static const dropZoneWidth = 560.0;

  /// Height of the Home drop zone.
  static const dropZoneHeight = 280.0;

  /// Icon in the Home drop zone.
  static const dropZoneIcon = 40.0;

  /// Border of the Home drop zone.
  static const dropZoneBorder = 1.5;

  /// Widest a Recent card on Home gets.
  static const recentCardMaxWidth = 280.0;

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
  static const scanStatusWidth = 220.0;

  /// Empty-state icon on the Music screen.
  static const emptyIcon = 48.0;
}

/// Elevation. See docs/06 — Elevation.
abstract final class LumeElevation {
  /// Floating panel: `0 12 32 rgba(0,0,0,.5)` + 1px [LumeColors.panelBorder].
  static const panel = [
    BoxShadow(color: Color(0x80000000), offset: Offset(0, 12), blurRadius: 32),
  ];
}

/// Page layout (docs/06 — Layout, P8-09): one frame for Home, Music,
/// Settings, Queue and the detail pages so wide windows don't stretch rows
/// edge to edge and every page header sits in the same place.
abstract final class LumeLayout {
  /// Space around a top-level page (Home, Music, Settings).
  static const pagePadding = EdgeInsets.fromLTRB(
    LumeSpacing.xxxl,
    LumeSpacing.xxl,
    LumeSpacing.xxxl,
    0,
  );

  /// Space around a page reached with a back arrow (Queue, album, artist,
  /// playlist): the arrow takes the header's left edge.
  static const subPagePadding = EdgeInsets.fromLTRB(
    LumeSpacing.xxxl,
    LumeSpacing.lg,
    LumeSpacing.xxxl,
    0,
  );

  /// Widest a page's content grows; wider windows center it.
  static const contentMaxWidth = 1280.0;

  /// Height of every page header row (title + actions).
  static const headerHeight = LumeSizes.minHit;

  /// Gap between a page header and the content under it.
  static const headerGap = LumeSpacing.lg;

  /// One Settings column at most this wide.
  static const settingsColumn = 560.0;

  /// Gap between the two Settings columns.
  static const settingsColumnGap = LumeSpacing.xxxl;

  /// Settings content this wide or wider shows two columns.
  static const settingsTwoColumns = settingsColumn * 2 + settingsColumnGap;

  /// The mini bar's middle group (transport + seek) stops growing here and
  /// stays centered.
  static const miniBarCenterMax = 720.0;
}
