import 'package:material_ui/material_ui.dart';

/// Every icon Lume draws (D-13, docs/06 — Icons). Phosphor (MIT, fonts bundled
/// in assets/fonts) Regular for the interface, filled for the active sidebar row, and Lume's own transport
/// glyphs (assets/fonts/LumeGlyphs.ttf, made by lume/plans/tools/lume_glyphs.py)
/// for play, pause, skip and the 10-second jumps.
///
/// Names describe what the icon is for, so a page never names a glyph set.
abstract final class LumeIcons {
  // Lume's own transport glyphs, drawn on Phosphor's grid and metrics.
  static const play = IconData(0xE000, fontFamily: _glyphs);
  static const pause = IconData(0xE001, fontFamily: _glyphs);
  static const skipForward = IconData(0xE002, fontFamily: _glyphs);
  static const skipBack = IconData(0xE003, fontFamily: _glyphs);
  static const back10 = IconData(0xE004, fontFamily: _glyphs);
  static const forward10 = IconData(0xE005, fontFamily: _glyphs);
  static const _glyphs = 'LumeGlyphs';

  /// How far in from its box a glyph drawn at [size] starts: Phosphor and
  /// Lume's glyphs leave 1/16 of the box empty on each side. Rows that
  /// line an icon up with text above or below it move the icon left by
  /// this much.
  static double inset(double size) => (size / 16).roundToDouble();
  static const _regular = 'PhosphorRegular';
  static const _fill = 'PhosphorFill';

  /// Lyrics are a plain microphone, as in most music apps; the hand-held
  /// stage microphone ([micVocal]) stays the Artists icon (UX-02).
  static const lyrics = IconData(0xe326, fontFamily: _regular);

  static const arrowDown = IconData(0xe03e, fontFamily: _regular);
  static const arrowLeft = IconData(0xe058, fontFamily: _regular);
  static const arrowUp = IconData(0xe08e, fontFamily: _regular);
  static const arrowUpDown = IconData(0xe098, fontFamily: _regular);
  static const audioLines = IconData(0xe802, fontFamily: _regular);
  static const audioWaveform = IconData(0xe802, fontFamily: _regular);
  static const camera = IconData(0xe10e, fontFamily: _regular);
  static const captions = IconData(0xe1a8, fontFamily: _regular);
  static const check = IconData(0xe182, fontFamily: _regular);
  static const chevronDown = IconData(0xe136, fontFamily: _regular);
  static const chevronLeft = IconData(0xe138, fontFamily: _regular);
  static const chevronRight = IconData(0xe13a, fontFamily: _regular);
  static const chevronUp = IconData(0xe13c, fontFamily: _regular);
  static const circleAlert = IconData(0xe4e2, fontFamily: _regular);
  static const circlePlay = IconData(0xe3d2, fontFamily: _regular);
  static const clock = IconData(0xe19a, fontFamily: _regular);
  static const cornerDownLeft = IconData(0xe044, fontFamily: _regular);
  static const disc3 = IconData(0xecac, fontFamily: _regular);
  static const discAlbum = IconData(0xecac, fontFamily: _regular);
  static const download = IconData(0xe20c, fontFamily: _regular);
  static const ellipsis = IconData(0xe1fe, fontFamily: _regular);
  static const externalLink = IconData(0xe5de, fontFamily: _regular);
  static const eye = IconData(0xe220, fontFamily: _regular);
  static const eyeOff = IconData(0xe224, fontFamily: _regular);
  static const fileInput = IconData(0xe232, fontFamily: _regular);
  static const fileWarning = IconData(0xe23c, fontFamily: _regular);
  static const fileX = IconData(0xe23c, fontFamily: _regular);
  static const film = IconData(0xe792, fontFamily: _regular);
  static const filmSlate = IconData(0xe8c2, fontFamily: _regular);
  static const folder = IconData(0xe25a, fontFamily: _regular);
  static const folderOpen = IconData(0xe256, fontFamily: _regular);
  static const folderPlus = IconData(0xe258, fontFamily: _regular);
  static const folderX = IconData(0xe254, fontFamily: _regular);
  static const gauge = IconData(0xe628, fontFamily: _regular);
  static const gripVertical = IconData(0xeae2, fontFamily: _regular);
  static const history = IconData(0xe1a0, fontFamily: _regular);
  static const house = IconData(0xe2c2, fontFamily: _regular);
  static const info = IconData(0xe2ce, fontFamily: _regular);
  static const keyRound = IconData(0xe2d6, fontFamily: _regular);
  static const libraryBig = IconData(0xe758, fontFamily: _regular);
  static const listMusic = IconData(0xe6aa, fontFamily: _regular);
  static const listOrdered = IconData(0xe2f6, fontFamily: _regular);
  static const lock = IconData(0xe2fa, fontFamily: _regular);
  static const logOut = IconData(0xe42a, fontFamily: _regular);
  static const maximize = IconData(0xe1d0, fontFamily: _regular);
  static const micVocal = IconData(0xe75c, fontFamily: _regular);
  static const minimize = IconData(0xe1ce, fontFamily: _regular);
  static const monitor = IconData(0xe32e, fontFamily: _regular);
  static const moon = IconData(0xe330, fontFamily: _regular);
  static const music = IconData(0xe33c, fontFamily: _regular);
  static const music2 = IconData(0xe340, fontFamily: _regular);
  static const palette = IconData(0xe6c8, fontFamily: _regular);
  static const panelLeft = IconData(0xec24, fontFamily: _regular);
  static const pencil = IconData(0xe3b4, fontFamily: _regular);
  static const pictureInPicture2 = IconData(0xe64c, fontFamily: _regular);
  static const plus = IconData(0xe3d4, fontFamily: _regular);
  static const refreshCw = IconData(0xe036, fontFamily: _regular);
  static const repeat = IconData(0xe3f6, fontFamily: _regular);
  static const repeat1 = IconData(0xe3f8, fontFamily: _regular);
  static const rotateCcw = IconData(0xe038, fontFamily: _regular);
  static const rotateCw = IconData(0xe036, fontFamily: _regular);
  static const scan = IconData(0xebb6, fontFamily: _regular);
  static const search = IconData(0xe30c, fontFamily: _regular);
  static const settings = IconData(0xe272, fontFamily: _regular);
  static const shuffle = IconData(0xe422, fontFamily: _regular);
  static const slidersHorizontal = IconData(0xe434, fontFamily: _regular);
  static const slidersVertical = IconData(0xebbc, fontFamily: _regular);
  static const squareArrowOutUpRight = IconData(0xe5de, fontFamily: _regular);
  static const sun = IconData(0xe472, fontFamily: _regular);
  static const television = IconData(0xe754, fontFamily: _regular);
  static const timer = IconData(0xe492, fontFamily: _regular);
  static const trash2 = IconData(0xe4a6, fontFamily: _regular);
  static const type = IconData(0xe6ee, fontFamily: _regular);
  static const upload = IconData(0xe4c0, fontFamily: _regular);
  static const user = IconData(0xe4c2, fontFamily: _regular);
  static const videoCamera = IconData(0xe4da, fontFamily: _regular);
  static const volume1 = IconData(0xe44c, fontFamily: _regular);
  static const volume2 = IconData(0xe44a, fontFamily: _regular);
  static const volumeX = IconData(0xe45c, fontFamily: _regular);
  static const x = IconData(0xe4f6, fontFamily: _regular);

  /// The filled form of [icon] for the active sidebar row, or [icon] itself
  /// when it has none.
  static IconData filled(IconData icon) => _filled[icon] ?? icon;

  static final _filled = <IconData, IconData>{
    history: const IconData(0xe1a0, fontFamily: _fill),
    house: const IconData(0xe2c2, fontFamily: _fill),
    filmSlate: const IconData(0xe8c2, fontFamily: _fill),
    television: const IconData(0xe754, fontFamily: _fill),
    videoCamera: const IconData(0xe4da, fontFamily: _fill),
    music2: const IconData(0xe340, fontFamily: _fill),
    disc3: const IconData(0xecac, fontFamily: _fill),
    micVocal: const IconData(0xe75c, fontFamily: _fill),
    settings: const IconData(0xe272, fontFamily: _fill),
    listMusic: const IconData(0xe6aa, fontFamily: _fill),
  };
}
