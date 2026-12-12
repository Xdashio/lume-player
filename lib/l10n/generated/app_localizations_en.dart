// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Lume';

  @override
  String get navHome => 'Home';

  @override
  String get navMusic => 'Music';

  @override
  String get navSettings => 'Settings';

  @override
  String get screenVideoPlayer => 'Lume Video Player';

  @override
  String get playerBack => 'Back';

  @override
  String get playerPlay => 'Play (Space)';

  @override
  String get playerPause => 'Pause (Space)';

  @override
  String get playerBack10 => 'Back 10 seconds (J)';

  @override
  String get playerForward10 => 'Forward 10 seconds (L)';

  @override
  String get playerMute => 'Mute (M)';

  @override
  String get playerUnmute => 'Unmute (M)';

  @override
  String get playerVolume => 'Volume';

  @override
  String get playerSeek => 'Seek';

  @override
  String get playerMiniPlayer => 'Mini-player (P)';

  @override
  String get playerSubtitles => 'Subtitles (C)';

  @override
  String get playerSettings => 'Settings (G)';

  @override
  String get playerFullscreen => 'Fullscreen (F)';

  @override
  String get playerExitFullscreen => 'Exit fullscreen (F)';

  @override
  String get homeDropPrompt => 'Drop a video here or';

  @override
  String get homeOpenFile => 'Open file';

  @override
  String get homeDropRelease => 'Drop to play';

  @override
  String get shortcutOpenFile => 'Ctrl+O';

  @override
  String get shortcutOpenFileMac => '⌘O';

  @override
  String get openFileFilterVideos => 'Videos';

  @override
  String get openErrorNotFound => 'That file can\'t be found.';

  @override
  String get openErrorUnsupported => 'Lume can\'t open that type of file.';

  @override
  String get openErrorFailed => 'That file couldn\'t be opened.';

  @override
  String get openSubtitleLoaded => 'Subtitles loaded';

  @override
  String homeOpenShortcut(String shortcut) {
    return '($shortcut)';
  }

  @override
  String resumePrompt(String time) {
    return 'Resume from $time?';
  }

  @override
  String get resumeAction => 'Resume';

  @override
  String get resumeStartOver => 'Start over';

  @override
  String get homeRecent => 'Recent';

  @override
  String recentResume(String time) {
    return 'Resume $time';
  }

  @override
  String get recentWatched => 'Watched';

  @override
  String get recentPlay => 'Play';

  @override
  String get recentRemove => 'Remove from recent';

  @override
  String get recentShowInFolder => 'Show in folder';

  @override
  String get recentRevealFailed => 'The folder couldn\'t be opened.';
}
