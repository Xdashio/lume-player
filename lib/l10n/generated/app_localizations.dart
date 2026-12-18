import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// Application title shown in the window title bar and task switcher.
  ///
  /// In en, this message translates to:
  /// **'Lume Video Player'**
  String get appTitle;

  /// Sidebar item and title of the Watch home, what to watch next (V-09).
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// Left rail navigation item and Music screen title.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get navMusic;

  /// Left rail navigation item and Settings screen title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// Top bar button that leaves the video player.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get playerBack;

  /// Control bar play button tooltip, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Play (Space)'**
  String get playerPlay;

  /// Control bar pause button tooltip, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Pause (Space)'**
  String get playerPause;

  /// Control bar button that seeks back 10 seconds, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds (J)'**
  String get playerBack10;

  /// Control bar button that seeks forward 10 seconds, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds (L)'**
  String get playerForward10;

  /// Volume button tooltip when sound is on, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Mute (M)'**
  String get playerMute;

  /// Volume button tooltip when muted, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Unmute (M)'**
  String get playerUnmute;

  /// Screen reader label of the volume slider.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get playerVolume;

  /// Screen reader label of the seek bar.
  ///
  /// In en, this message translates to:
  /// **'Seek'**
  String get playerSeek;

  /// Control bar mini-player button tooltip, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Mini-player (P)'**
  String get playerMiniPlayer;

  /// Mini-player button that puts the full window back, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Back to full window (P)'**
  String get miniPlayerRestore;

  /// Mini-player button that stops the video and closes the mini-player.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get miniPlayerClose;

  /// Control bar CC button tooltip; it opens the panel on the Subtitles page (P8-08). The C key, which only shows or hides subtitles, is not this button's shortcut.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get playerSubtitles;

  /// Control bar gear button that opens the player panel, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Settings (G)'**
  String get playerSettings;

  /// Control bar button that enters fullscreen, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen (F)'**
  String get playerFullscreen;

  /// Control bar button that leaves fullscreen, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Exit fullscreen (F)'**
  String get playerExitFullscreen;

  /// Home empty state button that shows the file dialog.
  ///
  /// In en, this message translates to:
  /// **'Open file'**
  String get homeOpenFile;

  /// Home drop zone text while files are dragged over it.
  ///
  /// In en, this message translates to:
  /// **'Drop to play'**
  String get homeDropRelease;

  /// Open file shortcut shown on Windows and Linux.
  ///
  /// In en, this message translates to:
  /// **'Ctrl+O'**
  String get shortcutOpenFile;

  /// Open file shortcut shown on macOS.
  ///
  /// In en, this message translates to:
  /// **'⌘O'**
  String get shortcutOpenFileMac;

  /// Name of the video file filter in the system file dialog.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get openFileFilterVideos;

  /// Name of the subtitle file filter in the system file dialog.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get openFileFilterSubtitles;

  /// Toast when a file to open doesn't exist.
  ///
  /// In en, this message translates to:
  /// **'That file can\'t be found.'**
  String get openErrorNotFound;

  /// Toast when dropped or picked files aren't videos or subtitles.
  ///
  /// In en, this message translates to:
  /// **'Lume can\'t open that type of file.'**
  String get openErrorUnsupported;

  /// Toast when opening a file failed for another reason.
  ///
  /// In en, this message translates to:
  /// **'That file couldn\'t be opened.'**
  String get openErrorFailed;

  /// Toast after a subtitle file is uploaded or dropped onto the playing video.
  ///
  /// In en, this message translates to:
  /// **'Subtitles loaded'**
  String get openSubtitleLoaded;

  /// Open file shortcut after the Open file button, in brackets.
  ///
  /// In en, this message translates to:
  /// **'({shortcut})'**
  String homeOpenShortcut(String shortcut);

  /// Toast when a video opens that was stopped partway.
  ///
  /// In en, this message translates to:
  /// **'Resume from {time}?'**
  String resumePrompt(String time);

  /// Toast button that jumps to the saved position.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeAction;

  /// Toast button that keeps playing from the start.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get resumeStartOver;

  /// Heading above the recent videos on Home.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get homeRecent;

  /// Recent video card: where the video will continue.
  ///
  /// In en, this message translates to:
  /// **'Stopped at {time}'**
  String recentResume(String time);

  /// Recent video card: the video was watched to the end.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get recentWatched;

  /// Recent video card: the video has no saved position yet.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get recentPlay;

  /// First run line on Home, before anything has played (D-11).
  ///
  /// In en, this message translates to:
  /// **'Drop a video anywhere here, or open one.'**
  String get homeWelcome;

  /// Second line on first run, next to Add music folder.
  ///
  /// In en, this message translates to:
  /// **'Music lives in its own library. Add a folder and Lume keeps it up to date.'**
  String get homeWelcomeMusic;

  /// First run button that adds a music folder to the library.
  ///
  /// In en, this message translates to:
  /// **'Add music folder'**
  String get homeAddMusicFolder;

  /// Season and episode read from a video's file name (V-01), like S1 E4.
  ///
  /// In en, this message translates to:
  /// **'S{season} E{episode}'**
  String videoEpisode(int season, int episode);

  /// Episode number read from a video's file name when it names no season.
  ///
  /// In en, this message translates to:
  /// **'Episode {episode}'**
  String videoEpisodeOnly(int episode);

  /// When a video was last watched, earlier today (V-03).
  ///
  /// In en, this message translates to:
  /// **'Today, {time}'**
  String videoToday(String time);

  /// When a video was last watched: yesterday (V-03).
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get videoYesterday;

  /// A video's length, an hour or more (V-04).
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String videoLengthHours(int hours, int minutes);

  /// A video's length, under an hour (V-04).
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String videoLengthMinutes(int minutes);

  /// Heading over every video played, under Continue watching (V-04).
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// History filter: every video.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get historyAll;

  /// History filter: videos started and not finished.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get historyInProgress;

  /// History filter: videos watched to the end.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get historyWatched;

  /// Hint in the box that searches History by title.
  ///
  /// In en, this message translates to:
  /// **'Search history'**
  String get historySearch;

  /// History group: played today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get historyToday;

  /// History group: played yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get historyYesterday;

  /// History group: played in the last seven days, before yesterday.
  ///
  /// In en, this message translates to:
  /// **'Earlier this week'**
  String get historyThisWeek;

  /// History group: played more than a week ago.
  ///
  /// In en, this message translates to:
  /// **'Older'**
  String get historyOlder;

  /// History column heading: how much was watched.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get historyProgress;

  /// History column heading: when it was last played.
  ///
  /// In en, this message translates to:
  /// **'Last watched'**
  String get historyLastWatched;

  /// History column heading: how long the video is.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get historyLength;

  /// History row: the video was opened but not watched.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get historyNotStarted;

  /// Link beside Continue watching when more videos are unfinished than fit the row.
  ///
  /// In en, this message translates to:
  /// **'See all {count}'**
  String historySeeAll(int count);

  /// History with the In progress or Watched filter and no videos.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet.'**
  String get historyEmpty;

  /// History search found nothing.
  ///
  /// In en, this message translates to:
  /// **'No videos match “{query}”.'**
  String historyNoMatch(String query);

  /// Tooltip of the ⋯ button on a History row or card.
  ///
  /// In en, this message translates to:
  /// **'More for {title}'**
  String historyMore(String title);

  /// Tooltip of the play button on a History row.
  ///
  /// In en, this message translates to:
  /// **'Play {title}'**
  String historyPlay(String title);

  /// Heading over unfinished videos on Recent (D-11).
  ///
  /// In en, this message translates to:
  /// **'Continue watching'**
  String get recentContinue;

  /// Heading over the other recent videos, under Continue watching.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get recentEarlier;

  /// How much of a video is left, under an hour.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min left'**
  String recentMinutesLeft(int minutes);

  /// How much of a video is left, an hour or more.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min left'**
  String recentHoursLeft(int hours, int minutes);

  /// Under a series card on Recent: episodes played and how many were watched to the end.
  ///
  /// In en, this message translates to:
  /// **'{count} episodes, {watched} watched'**
  String recentSeries(int count, int watched);

  /// Recent video card menu item.
  ///
  /// In en, this message translates to:
  /// **'Remove from history'**
  String get recentRemove;

  /// Recent video card menu item.
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get recentShowInFolder;

  /// Toast when Show in folder fails.
  ///
  /// In en, this message translates to:
  /// **'The folder couldn\'t be opened.'**
  String get recentRevealFailed;

  /// Heading over the player when a video can't be opened or played (P8-06).
  ///
  /// In en, this message translates to:
  /// **'Lume can\'t play this file'**
  String get playerCantPlay;

  /// Text under playerCantPlay.
  ///
  /// In en, this message translates to:
  /// **'It may be damaged, cut short, or in a format Lume doesn\'t support.'**
  String get playerCantPlayBody;

  /// Button on the can't-play message that shows the file dialog.
  ///
  /// In en, this message translates to:
  /// **'Open another file'**
  String get playerOpenAnother;

  /// Button on the can't-play message that leaves the player.
  ///
  /// In en, this message translates to:
  /// **'Back to Home'**
  String get playerBackHome;

  /// Caption on a Recent card whose file was moved or deleted (P8-06).
  ///
  /// In en, this message translates to:
  /// **'File not found'**
  String get recentMissing;

  /// Toast after clicking a Recent card whose file is gone.
  ///
  /// In en, this message translates to:
  /// **'{title} was moved or deleted.'**
  String recentMissingToast(String title);

  /// Toast button that takes a missing video off Recent.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get recentRemoveShort;

  /// On-screen note after a volume change.
  ///
  /// In en, this message translates to:
  /// **'Volume {percent}%'**
  String osdVolume(String percent);

  /// On-screen note after muting.
  ///
  /// In en, this message translates to:
  /// **'Muted'**
  String get osdMuted;

  /// On-screen note after a speed change.
  ///
  /// In en, this message translates to:
  /// **'Speed {speed}x'**
  String osdSpeed(String speed);

  /// On-screen note after seeking forward.
  ///
  /// In en, this message translates to:
  /// **'Forward {seconds}s'**
  String osdForward(String seconds);

  /// On-screen note after seeking back.
  ///
  /// In en, this message translates to:
  /// **'Back {seconds}s'**
  String osdBack(String seconds);

  /// On-screen note after jumping with the number keys.
  ///
  /// In en, this message translates to:
  /// **'Jump to {time}'**
  String osdJump(String time);

  /// On-screen note after shifting subtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitle offset {offset}s'**
  String osdSubtitleOffset(String offset);

  /// On-screen note after turning subtitles on.
  ///
  /// In en, this message translates to:
  /// **'Subtitles on'**
  String get osdSubtitlesOn;

  /// On-screen note after turning subtitles off.
  ///
  /// In en, this message translates to:
  /// **'Subtitles off'**
  String get osdSubtitlesOff;

  /// On-screen note when the video has no subtitle tracks.
  ///
  /// In en, this message translates to:
  /// **'No subtitles'**
  String get osdNoSubtitles;

  /// On-screen note after switching subtitle track.
  ///
  /// In en, this message translates to:
  /// **'Subtitles: {name}'**
  String osdSubtitleTrack(String name);

  /// On-screen note after switching audio track.
  ///
  /// In en, this message translates to:
  /// **'Audio: {name}'**
  String osdAudioTrack(String name);

  /// Name for a track that has no title or language.
  ///
  /// In en, this message translates to:
  /// **'Track {number}'**
  String osdTrackUnnamed(String number);

  /// On-screen note after stepping one frame.
  ///
  /// In en, this message translates to:
  /// **'Frame step'**
  String get osdFrameStep;

  /// Screen-reader name of the floating settings panel.
  ///
  /// In en, this message translates to:
  /// **'Player settings'**
  String get panelTitle;

  /// Tooltip of the panel header's back arrow.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get panelBack;

  /// Tooltip of a panel slider's reset icon.
  ///
  /// In en, this message translates to:
  /// **'Reset to {value}'**
  String panelResetTo(String value);

  /// Panel home row that opens the playback page.
  ///
  /// In en, this message translates to:
  /// **'Playback settings'**
  String get panelPlaybackSettings;

  /// Panel home row that opens the subtitle style page.
  ///
  /// In en, this message translates to:
  /// **'Subtitle style'**
  String get panelSubtitleSettings;

  /// Panel home tile and page title for subtitle tracks.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get panelSubtitles;

  /// Panel home tile and page title for audio tracks.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get panelAudio;

  /// Panel home tile showing the playback speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get panelSpeed;

  /// Panel home tile showing the zoom mode.
  ///
  /// In en, this message translates to:
  /// **'Zoom'**
  String get panelZoom;

  /// Panel value when subtitles or the sleep timer are off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get panelOff;

  /// Audio tile value when the video has no audio track.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get panelNoAudio;

  /// Zoom mode that keeps the video's own shape.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get panelZoomOriginal;

  /// Panel home row and page title for the sleep timer.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get panelSleepTimer;

  /// Panel home row with a switch that shows or hides subtitles.
  ///
  /// In en, this message translates to:
  /// **'Enable subtitles'**
  String get panelEnableSubtitles;

  /// Speed tile value, such as 1.5x.
  ///
  /// In en, this message translates to:
  /// **'{speed}x'**
  String panelSpeedValue(String speed);

  /// Zoom mode that fills the window, cropping the edges.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get panelZoomFill;

  /// Zoom mode that stretches the picture to the window's shape.
  ///
  /// In en, this message translates to:
  /// **'Stretch'**
  String get panelZoomStretch;

  /// Playback page slider that makes audio louder than 100%.
  ///
  /// In en, this message translates to:
  /// **'Volume boost'**
  String get panelVolumeBoost;

  /// Playback page row that opens brightness, contrast, saturation and hue.
  ///
  /// In en, this message translates to:
  /// **'Modify colors'**
  String get panelModifyColors;

  /// Tooltip on the speed value; double-clicking it lets you type any speed.
  ///
  /// In en, this message translates to:
  /// **'Double-click to type a speed'**
  String get panelCustomSpeedHint;

  /// Screen reader label of the box for typing a speed.
  ///
  /// In en, this message translates to:
  /// **'Custom speed, 0.1 to 4'**
  String get panelCustomSpeedLabel;

  /// A percentage on a panel slider, such as 300%.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String panelPercent(String value);

  /// Modify colors slider label.
  ///
  /// In en, this message translates to:
  /// **'Brightness'**
  String get panelBrightness;

  /// Modify colors slider label.
  ///
  /// In en, this message translates to:
  /// **'Contrast'**
  String get panelContrast;

  /// Modify colors slider label.
  ///
  /// In en, this message translates to:
  /// **'Saturation'**
  String get panelSaturation;

  /// Modify colors slider label.
  ///
  /// In en, this message translates to:
  /// **'Hue'**
  String get panelHue;

  /// Modify colors header action that resets all four colors.
  ///
  /// In en, this message translates to:
  /// **'Reset all'**
  String get panelResetAll;

  /// A hue in degrees, e.g. 90°.
  ///
  /// In en, this message translates to:
  /// **'{value}°'**
  String panelDegrees(String value);

  /// Audio page row and page title.
  ///
  /// In en, this message translates to:
  /// **'Audio delay'**
  String get panelAudioDelay;

  /// Hint under the audio delay buttons.
  ///
  /// In en, this message translates to:
  /// **'Sound before the picture? Use +.'**
  String get panelAudioDelayHint;

  /// Tooltip on an audio delay step button.
  ///
  /// In en, this message translates to:
  /// **'Change by {value}'**
  String panelAudioDelayStep(String value);

  /// Header action that resets a value to its default.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get panelReset;

  /// Audio delay page: scope for the current audio output (speakers, headphones).
  ///
  /// In en, this message translates to:
  /// **'This output'**
  String get panelThisOutput;

  /// Audio delay page: scope for this video only.
  ///
  /// In en, this message translates to:
  /// **'This video'**
  String get panelThisVideo;

  /// Caption under the delay when the This video scope is chosen.
  ///
  /// In en, this message translates to:
  /// **'Only this video'**
  String get panelOnlyThisVideo;

  /// Audio delay page: output delay plus video delay.
  ///
  /// In en, this message translates to:
  /// **'Total {value}'**
  String panelAudioDelayTotal(String value);

  /// OSD when the sound moves to an output that has a saved delay.
  ///
  /// In en, this message translates to:
  /// **'{output}: audio {value}'**
  String osdOutputDelay(String output, String value);

  /// Name for the audio output when the system does not say which device it is.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get panelSystemDefault;

  /// Sleep timer choice, e.g. "30 min".
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String panelSleepMinutes(String minutes);

  /// Sleep timer choice: pause when this video ends.
  ///
  /// In en, this message translates to:
  /// **'End of file'**
  String get panelSleepEndOfFile;

  /// Note under the sleep timer choices.
  ///
  /// In en, this message translates to:
  /// **'The sound fades out over the last 10 seconds, then the video pauses.'**
  String get panelSleepHint;

  /// Shown when the sleep timer pauses playback.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer paused the video'**
  String get osdSleepPaused;

  /// Subtitles page header action; opens Subtitle style.
  ///
  /// In en, this message translates to:
  /// **'Customize'**
  String get panelCustomize;

  /// Title of the Subtitle style page.
  ///
  /// In en, this message translates to:
  /// **'Subtitle style'**
  String get panelSubtitleStyle;

  /// Sample line shown on the video while the Subtitle style page is open.
  ///
  /// In en, this message translates to:
  /// **'This is how subtitles will look'**
  String get panelSubtitleSample;

  /// Subtitle style page: text size slider.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get panelSubtitleSize;

  /// Subtitle style page: text color swatches.
  ///
  /// In en, this message translates to:
  /// **'Color'**
  String get panelSubtitleColor;

  /// Subtitle style page: outline thickness slider.
  ///
  /// In en, this message translates to:
  /// **'Outline'**
  String get panelSubtitleOutline;

  /// Subtitle style page: box behind the text, on or off.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get panelSubtitleBackground;

  /// Subtitle style page: how see-through the box is.
  ///
  /// In en, this message translates to:
  /// **'Background opacity'**
  String get panelSubtitleOpacity;

  /// Subtitle style page: height on the video, 100 is the bottom edge.
  ///
  /// In en, this message translates to:
  /// **'Position'**
  String get panelSubtitlePosition;

  /// Subtitle style page: use this style for styled ASS/SSA subtitles too.
  ///
  /// In en, this message translates to:
  /// **'Override ASS styles'**
  String get panelAssOverride;

  /// Caption under Override ASS styles.
  ///
  /// In en, this message translates to:
  /// **'Off: styled (ASS) subtitles keep their own look.'**
  String get panelAssOverrideHint;

  /// Subtitle color swatch.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get colorWhite;

  /// Subtitle color swatch.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get colorYellow;

  /// Subtitle color swatch.
  ///
  /// In en, this message translates to:
  /// **'Cyan'**
  String get colorCyan;

  /// Subtitle color swatch.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get colorGreen;

  /// Subtitle color swatch.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get colorPink;

  /// Subtitles page row that loads a subtitle file.
  ///
  /// In en, this message translates to:
  /// **'Upload subtitle file'**
  String get panelUploadSubtitle;

  /// Subtitles page row that opens the sync page.
  ///
  /// In en, this message translates to:
  /// **'Sync subtitle to audio'**
  String get panelSyncSubtitle;

  /// Title of the page that shifts subtitles to match the audio.
  ///
  /// In en, this message translates to:
  /// **'Sync to audio'**
  String get panelSyncToAudio;

  /// Line under the waveform icon on the Sync subtitle to audio page.
  ///
  /// In en, this message translates to:
  /// **'Subtitles out of sync? We\'ll line them up for you.'**
  String get panelSyncIntro;

  /// Caption under the big offset figure on the Sync page (shown in capitals), and its screen-reader label.
  ///
  /// In en, this message translates to:
  /// **'Subtitle offset'**
  String get panelSubtitleOffset;

  /// Tooltip of an offset step button, e.g. 'Shift subtitles +0.1s'.
  ///
  /// In en, this message translates to:
  /// **'Shift subtitles {step}s'**
  String panelSubtitleOffsetStep(String step);

  /// Button on the Sync page: press as a line is spoken; the line on screen, or else the next one, then starts at that moment.
  ///
  /// In en, this message translates to:
  /// **'Line heard now'**
  String get panelLineHeardNow;

  /// Tooltip of the Line heard now button on the Sync page.
  ///
  /// In en, this message translates to:
  /// **'Press as you hear a line. The line on screen, or the next one, moves to now.'**
  String get panelLineHeardNowTooltip;

  /// Primary button on the Sync page that lines subtitles up with the audio automatically.
  ///
  /// In en, this message translates to:
  /// **'Start sync'**
  String get panelStartSync;

  /// Link under Start sync: a slower sync that also handles ad breaks and cut scenes.
  ///
  /// In en, this message translates to:
  /// **'Deep sync'**
  String get panelDeepSync;

  /// Tooltip of the Deep sync link on the Sync page.
  ///
  /// In en, this message translates to:
  /// **'Slower. Also handles ad breaks and cut scenes.'**
  String get panelDeepSyncTooltip;

  /// Shown with a spinner on the Sync page while a quick sync runs.
  ///
  /// In en, this message translates to:
  /// **'Lining up subtitles…'**
  String get panelSyncing;

  /// Shown with a spinner on the Sync page while a quick sync reads the video's sound. percent is 0 to 100.
  ///
  /// In en, this message translates to:
  /// **'Listening to the film… {percent}%'**
  String panelSyncReading(int percent);

  /// Shown with a spinner on the Sync page once the sound is read and the lines are being matched.
  ///
  /// In en, this message translates to:
  /// **'Matching lines to speech…'**
  String get panelSyncMatching;

  /// Toast and Sync page line after a quick sync that also fixed the subtitles' frame rate (for example lines made for a 25 fps release on a 23.976 fps video).
  ///
  /// In en, this message translates to:
  /// **'Subtitles synced. They were timed for another frame rate, so Lume stretched them to fit.'**
  String get syncStretched;

  /// Shown with a spinner on the Sync page while a deep sync runs.
  ///
  /// In en, this message translates to:
  /// **'Deep sync running…'**
  String get panelDeepSyncing;

  /// Button next to the spinner that stops a running sync.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get panelSyncCancel;

  /// Toast after a sync. shift is signed, e.g. +1.2 or -0.4.
  ///
  /// In en, this message translates to:
  /// **'Subtitles shifted by {shift}s'**
  String syncShifted(String shift);

  /// Toast after a sync when the shift could not be worked out.
  ///
  /// In en, this message translates to:
  /// **'Subtitles synced'**
  String get syncDone;

  /// Toast when the automatic sync fails.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sync these subtitles.'**
  String get syncFailed;

  /// Toast when a quick sync finds no place where the subtitle lines fit the speech in the video's sound.
  ///
  /// In en, this message translates to:
  /// **'These subtitles don\'t match the speech. They may be for another version of the video.'**
  String get syncNoMatch;

  /// Toast action after a failed quick sync.
  ///
  /// In en, this message translates to:
  /// **'Try Deep sync'**
  String get syncTryDeep;

  /// Toast action after a failed sync: use the offset buttons instead.
  ///
  /// In en, this message translates to:
  /// **'Adjust manually'**
  String get syncAdjustManually;

  /// Toast when the selected subtitle is drawn from pictures (PGS, VobSub).
  ///
  /// In en, this message translates to:
  /// **'Can\'t auto-sync image subtitles. Use the offset buttons.'**
  String get syncImageSubtitles;

  /// Toast when Start sync is pressed with subtitles off.
  ///
  /// In en, this message translates to:
  /// **'Pick a subtitle to sync first.'**
  String get syncNoSubtitle;

  /// Toast when alass or ffmpeg cannot be found.
  ///
  /// In en, this message translates to:
  /// **'The sync tools are missing from this install.'**
  String get syncToolsMissing;

  /// Hint at the bottom of the Sync page about the keyboard shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Z / X move subtitles 0.1s, Shift + Z / X move 1s. Saved for this video.'**
  String get panelSyncKeysHint;

  /// Subtitles page row that searches for subtitles online.
  ///
  /// In en, this message translates to:
  /// **'Search online'**
  String get panelSearchOnline;

  /// Subtitles page note when the file has no subtitle tracks.
  ///
  /// In en, this message translates to:
  /// **'This video has no subtitles'**
  String get panelNoSubtitleTracks;

  /// Hint in the Subtitles page search box, which filters the tracks and the online languages by name.
  ///
  /// In en, this message translates to:
  /// **'Find a language'**
  String get panelSearchSubtitles;

  /// Caption above online subtitle languages.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get onlineHeader;

  /// Caption above online languages found by the title in the file name rather than the file itself.
  ///
  /// In en, this message translates to:
  /// **'Online, matched by name'**
  String get onlineHeaderByName;

  /// Row while the online subtitle search runs.
  ///
  /// In en, this message translates to:
  /// **'Searching online…'**
  String get onlineSearching;

  /// Row when the online search found nothing.
  ///
  /// In en, this message translates to:
  /// **'No subtitles found online'**
  String get onlineNone;

  /// Row or toast when the network is unreachable.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get onlineOffline;

  /// Row when no OpenSubtitles API key is set.
  ///
  /// In en, this message translates to:
  /// **'Online search needs an OpenSubtitles API key'**
  String get onlineNeedsKey;

  /// Row or toast when OpenSubtitles refuses the sign-in or key.
  ///
  /// In en, this message translates to:
  /// **'Sign in to OpenSubtitles again'**
  String get onlineSignInAgain;

  /// Row or toast when OpenSubtitles rate-limits.
  ///
  /// In en, this message translates to:
  /// **'OpenSubtitles is busy. Try again in a moment.'**
  String get onlineBusy;

  /// Row when the online search failed for another reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t search online'**
  String get onlineFailed;

  /// Button that runs the online search again.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get onlineRetry;

  /// Button beside 'Online search needs an OpenSubtitles API key' in the player panel; opens a page to paste one.
  ///
  /// In en, this message translates to:
  /// **'Add key'**
  String get panelAddKey;

  /// Title of the player panel page for pasting an OpenSubtitles API key.
  ///
  /// In en, this message translates to:
  /// **'OpenSubtitles API key'**
  String get panelAddKeyTitle;

  /// Toast when the daily download quota is used.
  ///
  /// In en, this message translates to:
  /// **'Download limit reached. Resets at {time}. Sign in for more.'**
  String onlineQuota(String time);

  /// Toast when the daily download quota is used and no reset time is known.
  ///
  /// In en, this message translates to:
  /// **'Download limit reached. Sign in for more.'**
  String get onlineQuotaNoTime;

  /// Toast after an online subtitle was loaded from a file saved earlier.
  ///
  /// In en, this message translates to:
  /// **'Loaded'**
  String get onlineLoaded;

  /// Toast after downloading an online subtitle, with the downloads left today.
  ///
  /// In en, this message translates to:
  /// **'Loaded · {count, plural, =1{1 download left today} other{{count} downloads left today}}'**
  String onlineLoadedLeft(int count);

  /// Toast when a download failed for another reason.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download subtitles'**
  String get onlineDownloadFailed;

  /// Badge on a result that matched the file itself.
  ///
  /// In en, this message translates to:
  /// **'Exact match'**
  String get onlineExactMatch;

  /// How many times a result was downloaded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 download} other{{count} downloads}}'**
  String onlineDownloads(int count);

  /// Badge on a result for deaf and hard-of-hearing viewers.
  ///
  /// In en, this message translates to:
  /// **'SDH'**
  String get onlineHearingImpaired;

  /// Hint in the Search online page title box.
  ///
  /// In en, this message translates to:
  /// **'Movie or show title'**
  String get onlineTitleHint;

  /// Button that searches online by the typed title.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get onlineSearch;

  /// Settings section with online accounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get settingsAccounts;

  /// Name of the subtitle service in Settings → Accounts.
  ///
  /// In en, this message translates to:
  /// **'OpenSubtitles'**
  String get osAccountTitle;

  /// Shown under OpenSubtitles while signed out.
  ///
  /// In en, this message translates to:
  /// **'Sign in to download more subtitles: 20 a day with a free account, 5 without one.'**
  String get osSignedOutHint;

  /// Shown when the server refused the stored sign-in.
  ///
  /// In en, this message translates to:
  /// **'Your sign-in expired. Sign in again to keep your download limit.'**
  String get osExpired;

  /// Username field label.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get osUsername;

  /// Password field label.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get osPassword;

  /// Tooltip of the eye button in a password or key field.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get osShowPassword;

  /// Tooltip of the eye button while the password or key shows.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get osHidePassword;

  /// Button that signs in to OpenSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get osSignIn;

  /// Button that signs out of OpenSubtitles.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get osSignOut;

  /// Hint under the sign-in form.
  ///
  /// In en, this message translates to:
  /// **'No account yet? Make a free one at opensubtitles.com.'**
  String get osNoAccount;

  /// Account line while signed in.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {username}'**
  String osSignedInAs(String username);

  /// Badge for a VIP account.
  ///
  /// In en, this message translates to:
  /// **'VIP'**
  String get osVip;

  /// Download allowance while signed in.
  ///
  /// In en, this message translates to:
  /// **'{remaining} of {allowed} downloads left today'**
  String osDownloadsLeft(int remaining, int allowed);

  /// Shown while the account details load.
  ///
  /// In en, this message translates to:
  /// **'Checking your downloads…'**
  String get osCheckingDownloads;

  /// Shown when the account details failed to load.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check your downloads.'**
  String get osDownloadsFailed;

  /// Sign-in refused.
  ///
  /// In en, this message translates to:
  /// **'Wrong username or password.'**
  String get osWrongPassword;

  /// Sign in pressed with an empty field.
  ///
  /// In en, this message translates to:
  /// **'Enter your username and password.'**
  String get osFillBoth;

  /// Sign-in needs an API key and there is none.
  ///
  /// In en, this message translates to:
  /// **'Add an API key above before you sign in.'**
  String get osNeedsKeyToSignIn;

  /// Any other sign-in failure.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t sign in. Try again in a moment.'**
  String get osSignInFailed;

  /// Shown when there is no keychain to store secrets in.
  ///
  /// In en, this message translates to:
  /// **'Lume couldn\'t save this on your computer. It needs a keychain, like GNOME Keyring or KWallet.'**
  String get osKeychainMissing;

  /// Expandable part of the OpenSubtitles card.
  ///
  /// In en, this message translates to:
  /// **'Advanced'**
  String get osAdvanced;

  /// Title of the own API key setting.
  ///
  /// In en, this message translates to:
  /// **'Use my own API key'**
  String get osOwnKeyTitle;

  /// Key status: built-in key in use.
  ///
  /// In en, this message translates to:
  /// **'Online search uses the key built into Lume.'**
  String get osKeyBuiltIn;

  /// Key status: the user's own key in use.
  ///
  /// In en, this message translates to:
  /// **'Using your own key ending in {ending}.'**
  String osKeyOwn(String ending);

  /// Hint in the API key field.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get osKeyHint;

  /// Help under the API key field.
  ///
  /// In en, this message translates to:
  /// **'You can make a key in your OpenSubtitles profile, under API consumers.'**
  String get osKeyHelp;

  /// Button that saves the own API key.
  ///
  /// In en, this message translates to:
  /// **'Save key'**
  String get osSaveKey;

  /// Button that goes back to the built-in key.
  ///
  /// In en, this message translates to:
  /// **'Remove my key'**
  String get osRemoveKey;

  /// The typed key has the wrong shape.
  ///
  /// In en, this message translates to:
  /// **'That doesn\'t look like an OpenSubtitles API key.'**
  String get osKeyInvalid;

  /// Button that picks a music folder to add to the library.
  ///
  /// In en, this message translates to:
  /// **'Add folder'**
  String get musicAddFolder;

  /// First-run Music screen heading.
  ///
  /// In en, this message translates to:
  /// **'Add your music folder'**
  String get musicEmptyTitle;

  /// First-run Music screen text under the heading.
  ///
  /// In en, this message translates to:
  /// **'Lume finds your songs, albums and artists and keeps them up to date.'**
  String get musicEmptyBody;

  /// Music header while the library is scanned.
  ///
  /// In en, this message translates to:
  /// **'Scanning {scanned} / {total}'**
  String musicScanning(int scanned, int total);

  /// Music header while a scan starts and the file count is not known yet.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get musicScanStarting;

  /// Toast when adding a music folder fails.
  ///
  /// In en, this message translates to:
  /// **'That folder couldn\'t be added.'**
  String get musicFolderFailed;

  /// Music tab.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get musicTabSongs;

  /// Music tab.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get musicTabAlbums;

  /// Music tab.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get musicTabArtists;

  /// Music tab.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get musicTabPlaylists;

  /// Tooltip of the Songs sort button.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get musicSortBy;

  /// Songs sort option and column heading.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get musicSortTitle;

  /// Songs sort option.
  ///
  /// In en, this message translates to:
  /// **'Artist'**
  String get musicSortArtist;

  /// Songs sort option and column heading.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get musicSortAlbum;

  /// Songs sort option.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get musicSortDateAdded;

  /// Songs sort option.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get musicSortDuration;

  /// Songs, Albums or Artists tab while the first scan has found nothing yet.
  ///
  /// In en, this message translates to:
  /// **'Looking for songs…'**
  String get musicNoSongsYet;

  /// Songs, Albums or Artists tab when a finished scan found nothing.
  ///
  /// In en, this message translates to:
  /// **'No songs found in your music folders.'**
  String get musicNothingFound;

  /// Playlists tab, empty.
  ///
  /// In en, this message translates to:
  /// **'No playlists yet'**
  String get musicNoPlaylists;

  /// Playlists tab, empty: text under the heading.
  ///
  /// In en, this message translates to:
  /// **'Make one here, or bring one in from an .m3u file.'**
  String get musicNoPlaylistsBody;

  /// Playlists tab button, and the name dialog it opens.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get musicNewPlaylist;

  /// Playlists tab button: read an .m3u file into a playlist.
  ///
  /// In en, this message translates to:
  /// **'Import .m3u'**
  String get musicImportM3u;

  /// Playlist page menu: write the playlist out as an .m3u file.
  ///
  /// In en, this message translates to:
  /// **'Export .m3u'**
  String get musicExportM3u;

  /// Playlist menu item.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get musicPlaylistRename;

  /// Playlist menu item.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get musicPlaylistDelete;

  /// Name dialog: the text field's placeholder.
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get musicPlaylistNameHint;

  /// Toast after a playlist was made.
  ///
  /// In en, this message translates to:
  /// **'Created {name}'**
  String musicPlaylistCreated(String name);

  /// Toast after a playlist was renamed.
  ///
  /// In en, this message translates to:
  /// **'Playlist renamed'**
  String get musicPlaylistRenamed;

  /// Toast after a playlist was deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {name}'**
  String musicPlaylistDeleted(String name);

  /// Delete confirmation dialog: its heading.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String musicDeletePlaylistTitle(String name);

  /// Delete confirmation dialog: text under the heading.
  ///
  /// In en, this message translates to:
  /// **'Its songs stay in your library.'**
  String get musicDeletePlaylistBody;

  /// Playlist page when the playlist was deleted.
  ///
  /// In en, this message translates to:
  /// **'This playlist is no longer here.'**
  String get musicPlaylistGone;

  /// Toast when a playlist couldn't be created, changed or deleted.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t change the playlist.'**
  String get musicPlaylistFailed;

  /// Toast when an .m3u import couldn't read its file.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that .m3u file.'**
  String get musicImportFailed;

  /// Toast when an .m3u export couldn't write its file.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t write that .m3u file.'**
  String get musicExportFailed;

  /// Toast after an .m3u import: what it made, and how much of the file Lume could use.
  ///
  /// In en, this message translates to:
  /// **'Imported {name} · {added} added · {missing} skipped'**
  String musicImported(String name, int added, int missing);

  /// Toast after a playlist was written out as an .m3u file.
  ///
  /// In en, this message translates to:
  /// **'Exported {name}'**
  String musicExported(String name);

  /// Toast after a song was added to a playlist from its menu.
  ///
  /// In en, this message translates to:
  /// **'Added {title} to {playlist}'**
  String musicAddedToPlaylist(String title, String playlist);

  /// Toast after several picked songs were added to a playlist.
  ///
  /// In en, this message translates to:
  /// **'Added {count} songs to {playlist}'**
  String musicAddedManyToPlaylist(int count, String playlist);

  /// Song menu item when several songs are picked.
  ///
  /// In en, this message translates to:
  /// **'Play {count} songs'**
  String musicPlayPicked(int count);

  /// Toast after a song was taken out of a playlist.
  ///
  /// In en, this message translates to:
  /// **'Removed from the playlist'**
  String get musicRemovedFromPlaylist;

  /// Playlist page: tooltip of a song's drag handle.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get musicPlaylistDrag;

  /// Playlist page: tooltip of a song's remove button.
  ///
  /// In en, this message translates to:
  /// **'Remove from playlist'**
  String get musicRemoveFromPlaylist;

  /// Tooltip of the button that opens a playlist's menu.
  ///
  /// In en, this message translates to:
  /// **'Playlist actions'**
  String get musicPlaylistMenu;

  /// Playlist page with no songs in it.
  ///
  /// In en, this message translates to:
  /// **'No songs here yet'**
  String get musicPlaylistEmpty;

  /// Playlist page with no songs in it: text under the heading.
  ///
  /// In en, this message translates to:
  /// **'Find songs below, or right-click a song anywhere and choose “Add to playlist”.'**
  String get musicPlaylistEmptyBody;

  /// Small label over one playlist's name on its page.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get musicPlaylistEyebrow;

  /// Heading over the search box under a playlist.
  ///
  /// In en, this message translates to:
  /// **'Find songs to add'**
  String get musicFindSongs;

  /// Hint in that search box.
  ///
  /// In en, this message translates to:
  /// **'Search your songs'**
  String get musicFindSongsHint;

  /// When the playlist finder finds nothing.
  ///
  /// In en, this message translates to:
  /// **'No songs match “{query}”.'**
  String musicFindNothing(String query);

  /// Button that adds a found song to the playlist.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get musicFindAdd;

  /// Shown in place of Add for a song already in the playlist.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get musicFindAdded;

  /// Album or artist page button.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get musicPlay;

  /// No description provided for @musicPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get musicPause;

  /// Album or artist page button.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get musicShuffle;

  /// Tooltip on music actions that do nothing yet.
  ///
  /// In en, this message translates to:
  /// **'Coming soon'**
  String get musicComingSoon;

  /// Number of songs.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 song} other{{count} songs}}'**
  String musicSongCount(int count);

  /// Total length of a list of songs, an hour or more.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String musicLengthHours(int hours, int minutes);

  /// Total length of a list of songs, under an hour.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String musicLengthMinutes(int minutes);

  /// Screen-reader label of the Play button over a hovered album card.
  ///
  /// In en, this message translates to:
  /// **'Play {album}'**
  String musicPlayAlbum(String album);

  /// Label of the round Play on a playlist card.
  ///
  /// In en, this message translates to:
  /// **'Play {name}'**
  String musicPlayPlaylist(String name);

  /// Tooltip of the menu with row density and Date added order over the Songs table.
  ///
  /// In en, this message translates to:
  /// **'View options'**
  String get musicViewOptions;

  /// Albums order: newest added first.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get musicSortRecentlyAdded;

  /// Albums order: newest year first.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get musicSortYear;

  /// Albums order: by album name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get musicSortName;

  /// Label before the Albums order menu.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get musicSortLabel;

  /// Number of albums.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 album} other{{count} albums}}'**
  String musicAlbumCount(int count);

  /// Heading over the albums on an artist page.
  ///
  /// In en, this message translates to:
  /// **'Albums'**
  String get musicAlbumsHeading;

  /// Heading over the songs on an artist page.
  ///
  /// In en, this message translates to:
  /// **'Songs'**
  String get musicSongsHeading;

  /// Heading over one disc's songs on an album page with more than one disc.
  ///
  /// In en, this message translates to:
  /// **'Disc {number}'**
  String musicDisc(int number);

  /// Heading over an artist's most played songs on their page.
  ///
  /// In en, this message translates to:
  /// **'Most played'**
  String get musicMostPlayed;

  /// Heading over all of an artist's songs, under Most played.
  ///
  /// In en, this message translates to:
  /// **'All songs'**
  String get musicAllSongs;

  /// A lossy file's bitrate on an album page, like 320 kbps.
  ///
  /// In en, this message translates to:
  /// **'{rate} kbps'**
  String musicKbps(int rate);

  /// A sample rate on an album page, like 44.1 kHz.
  ///
  /// In en, this message translates to:
  /// **'{rate} kHz'**
  String musicKhz(String rate);

  /// Album page when the album was removed.
  ///
  /// In en, this message translates to:
  /// **'This album is no longer in your library.'**
  String get musicAlbumGone;

  /// Artist page when the artist was removed.
  ///
  /// In en, this message translates to:
  /// **'This artist is no longer in your library.'**
  String get musicArtistGone;

  /// Song right-click menu.
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get musicPlayNext;

  /// Song right-click menu.
  ///
  /// In en, this message translates to:
  /// **'Add to queue'**
  String get musicAddToQueue;

  /// Song right-click menu.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get musicAddToPlaylist;

  /// Song right-click menu.
  ///
  /// In en, this message translates to:
  /// **'Go to album'**
  String get musicGoToAlbum;

  /// Song right-click menu.
  ///
  /// In en, this message translates to:
  /// **'Go to artist'**
  String get musicGoToArtist;

  /// Song right-click menu.
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get musicShowInFolder;

  /// Tooltip on the button that opens a song's menu.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get musicMore;

  /// Tooltip on the … menu beside Play and Shuffle on an album page.
  ///
  /// In en, this message translates to:
  /// **'More for this album'**
  String get musicAlbumMore;

  /// Music search found nothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches “{query}”'**
  String musicNoResults(String query);

  /// Under musicNoResults.
  ///
  /// In en, this message translates to:
  /// **'Try fewer words, or check the spelling.'**
  String get musicNoResultsBody;

  /// Heading over artists in search results.
  ///
  /// In en, this message translates to:
  /// **'Artists'**
  String get musicArtistsHeading;

  /// No description provided for @settingsMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get settingsMusic;

  /// No description provided for @settingsReplayGain.
  ///
  /// In en, this message translates to:
  /// **'Loudness (ReplayGain)'**
  String get settingsReplayGain;

  /// No description provided for @settingsReplayGainHint.
  ///
  /// In en, this message translates to:
  /// **'Evens out loud and quiet songs that carry ReplayGain tags.'**
  String get settingsReplayGainHint;

  /// No description provided for @settingsReplayGainOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsReplayGainOff;

  /// No description provided for @settingsReplayGainTrack.
  ///
  /// In en, this message translates to:
  /// **'Per song'**
  String get settingsReplayGainTrack;

  /// No description provided for @settingsReplayGainAlbum.
  ///
  /// In en, this message translates to:
  /// **'Per album'**
  String get settingsReplayGainAlbum;

  /// No description provided for @settingsGapless.
  ///
  /// In en, this message translates to:
  /// **'Gapless playback'**
  String get settingsGapless;

  /// No description provided for @settingsGaplessHint.
  ///
  /// In en, this message translates to:
  /// **'No silence between songs.'**
  String get settingsGaplessHint;

  /// No description provided for @settingsPlayback.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get settingsPlayback;

  /// No description provided for @settingsHwdec.
  ///
  /// In en, this message translates to:
  /// **'Hardware decoding'**
  String get settingsHwdec;

  /// No description provided for @settingsHwdecHint.
  ///
  /// In en, this message translates to:
  /// **'Picture flickers or scratches? Try Compatible, then Off.'**
  String get settingsHwdecHint;

  /// No description provided for @settingsHwdecFast.
  ///
  /// In en, this message translates to:
  /// **'Fast'**
  String get settingsHwdecFast;

  /// No description provided for @settingsHwdecCompatible.
  ///
  /// In en, this message translates to:
  /// **'Compatible'**
  String get settingsHwdecCompatible;

  /// No description provided for @settingsHwdecOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsHwdecOff;

  /// No description provided for @queueTitle.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queueTitle;

  /// No description provided for @queueOpen.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queueOpen;

  /// No description provided for @queueNowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get queueNowPlaying;

  /// No description provided for @queueUpNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get queueUpNext;

  /// No description provided for @queueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing in the queue'**
  String get queueEmpty;

  /// No description provided for @queueEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Play a song, or pick Add to queue in a song\'s menu.'**
  String get queueEmptyHint;

  /// No description provided for @queueNothingNext.
  ///
  /// In en, this message translates to:
  /// **'Nothing after this song.'**
  String get queueNothingNext;

  /// No description provided for @queueClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get queueClear;

  /// Toast after Clear empties the queue (the playing song stays); it has an Undo button.
  ///
  /// In en, this message translates to:
  /// **'Queue cleared'**
  String get queueCleared;

  /// Button on the queue: makes a new playlist of the song playing and every song up next.
  ///
  /// In en, this message translates to:
  /// **'Save as playlist'**
  String get queueSaveAsPlaylist;

  /// Toast button that takes back what was just done.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get toastUndo;

  /// Toast button after songs were added to a playlist; opens that playlist.
  ///
  /// In en, this message translates to:
  /// **'Open playlist'**
  String get musicOpenPlaylist;

  /// Toast after picked songs were taken out of a playlist; it has an Undo button.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Removed 1 song from the playlist} other{Removed {count} songs from the playlist}}'**
  String musicRemovedManyFromPlaylist(int count);

  /// No description provided for @queueRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from queue'**
  String get queueRemove;

  /// No description provided for @queueShuffleOn.
  ///
  /// In en, this message translates to:
  /// **'Shuffle is on'**
  String get queueShuffleOn;

  /// No description provided for @queueShuffleOff.
  ///
  /// In en, this message translates to:
  /// **'Shuffle is off'**
  String get queueShuffleOff;

  /// No description provided for @queueRepeatOff.
  ///
  /// In en, this message translates to:
  /// **'Repeat is off'**
  String get queueRepeatOff;

  /// No description provided for @queueRepeatAll.
  ///
  /// In en, this message translates to:
  /// **'Repeating the queue'**
  String get queueRepeatAll;

  /// No description provided for @queueRepeatOne.
  ///
  /// In en, this message translates to:
  /// **'Repeating this song'**
  String get queueRepeatOne;

  /// No description provided for @queueDrag.
  ///
  /// In en, this message translates to:
  /// **'Drag to move'**
  String get queueDrag;

  /// No description provided for @queueAddedNext.
  ///
  /// In en, this message translates to:
  /// **'{title} plays next'**
  String queueAddedNext(String title);

  /// No description provided for @queueAdded.
  ///
  /// In en, this message translates to:
  /// **'Added {title} to the queue'**
  String queueAdded(String title);

  /// No description provided for @queueAddedMany.
  ///
  /// In en, this message translates to:
  /// **'Added {count} songs to the queue'**
  String queueAddedMany(int count);

  /// No description provided for @queueAddedNextMany.
  ///
  /// In en, this message translates to:
  /// **'{count} songs play next'**
  String queueAddedNextMany(int count);

  /// Title of the equalizer dialog (Ctrl+E).
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get equalizerTitle;

  /// Equalizer dialog toggle label.
  ///
  /// In en, this message translates to:
  /// **'Enable equalizer'**
  String get equalizerEnable;

  /// Equalizer dialog preset dropdown label.
  ///
  /// In en, this message translates to:
  /// **'Preset'**
  String get equalizerPreset;

  /// Equalizer dialog preamp slider label.
  ///
  /// In en, this message translates to:
  /// **'Preamp'**
  String get equalizerPreamp;

  /// Preset name shown once a band or the preamp was moved by hand.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get equalizerCustom;

  /// Toast when the equalizer settings couldn't be saved.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the equalizer.'**
  String get equalizerSaveFailed;

  /// Equalizer dialog button that resets all bands and preamp.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get equalizerReset;

  /// Closes the equalizer dialog; changes are already applied.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get equalizerDone;

  /// Label of one equalizer band slider, e.g. 'Band 31'.
  ///
  /// In en, this message translates to:
  /// **'Band {band}'**
  String equalizerBand(String band);

  /// Equalizer band or preamp value readout, e.g. '+6 dB'.
  ///
  /// In en, this message translates to:
  /// **'{value} dB'**
  String equalizerDecibels(String value);

  /// Semantics label of the mini bar at the bottom.
  ///
  /// In en, this message translates to:
  /// **'Music player'**
  String get miniBarLabel;

  /// Mini bar play button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Play (Space)'**
  String get miniBarPlay;

  /// Mini bar pause button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Pause (Space)'**
  String get miniBarPause;

  /// Mini bar equalizer button tooltip; mod is Ctrl or ⌘.
  ///
  /// In en, this message translates to:
  /// **'Equalizer ({mod}+E)'**
  String miniBarEqualizer(String mod);

  /// Video panel row that opens the equalizer dialog.
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get panelEqualizer;

  /// Panel value when a feature such as the equalizer is on.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get panelOn;

  /// Mini bar previous button tooltip; mod is Ctrl or ⌘.
  ///
  /// In en, this message translates to:
  /// **'Previous ({mod}+←)'**
  String miniBarPrevious(String mod);

  /// Mini bar next button tooltip; mod is Ctrl or ⌘.
  ///
  /// In en, this message translates to:
  /// **'Next ({mod}+→)'**
  String miniBarNext(String mod);

  /// Mini bar lyrics button tooltip; opens Now Playing on the Lyrics tab. mod is Ctrl or ⌘.
  ///
  /// In en, this message translates to:
  /// **'Lyrics ({mod}+L)'**
  String miniBarLyrics(String mod);

  /// Mini bar shuffle button tooltip while shuffle is on; mod is Ctrl or ⌘.
  ///
  /// In en, this message translates to:
  /// **'Shuffle is on ({mod}+S)'**
  String miniBarShuffleOn(String mod);

  /// Mini bar shuffle button tooltip while shuffle is off; mod is Ctrl or ⌘.
  ///
  /// In en, this message translates to:
  /// **'Shuffle is off ({mod}+S)'**
  String miniBarShuffleOff(String mod);

  /// Mini bar repeat button tooltip; a click repeats the queue. mod is Ctrl or ⌘.
  ///
  /// In en, this message translates to:
  /// **'Repeat is off ({mod}+R)'**
  String miniBarRepeatOff(String mod);

  /// Mini bar repeat button tooltip while the queue repeats; a click repeats this song. mod is Ctrl or ⌘.
  ///
  /// In en, this message translates to:
  /// **'Repeating the queue ({mod}+R)'**
  String miniBarRepeatAll(String mod);

  /// Mini bar repeat button tooltip while one song repeats; a click turns repeat off. mod is Ctrl or ⌘.
  ///
  /// In en, this message translates to:
  /// **'Repeating this song ({mod}+R)'**
  String miniBarRepeatOne(String mod);

  /// Mini bar queue button tooltip.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get miniBarQueue;

  /// Mini bar queue button tooltip while the queue page shows.
  ///
  /// In en, this message translates to:
  /// **'Close queue'**
  String get miniBarCloseQueue;

  /// Mini bar close button tooltip, shown while the music is paused: takes the song and its queue away.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get miniBarCloseMusic;

  /// Toast after the mini bar close button, with an Undo action.
  ///
  /// In en, this message translates to:
  /// **'Music closed'**
  String get miniBarMusicClosed;

  /// Button that closes a dialog without doing anything.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// Button that confirms making something new.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get actionCreate;

  /// Button that confirms a dialog's change.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// Button that closes a dialog.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// Settings section for app-wide choices.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get settingsGeneral;

  /// Title of the help about opening files with Lume from the file manager.
  ///
  /// In en, this message translates to:
  /// **'Open files with Lume'**
  String get settingsOpenWith;

  /// How to make Lume open files from the file manager.
  ///
  /// In en, this message translates to:
  /// **'In your file manager, right-click a file, choose Open with, then Lume Video Player.'**
  String get settingsOpenWithHint;

  /// Settings → Playback: how far the arrow keys jump.
  ///
  /// In en, this message translates to:
  /// **'Seek step'**
  String get settingsSeekStep;

  /// A number of seconds, short.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String settingsSeconds(int seconds);

  /// Settings → Playback: what happens when a video was watched before.
  ///
  /// In en, this message translates to:
  /// **'Resume where you left off'**
  String get settingsResume;

  /// Resume choice: ask each time.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get settingsResumeAsk;

  /// Resume choice: always resume.
  ///
  /// In en, this message translates to:
  /// **'Always'**
  String get settingsResumeAlways;

  /// Resume choice: always start from the beginning.
  ///
  /// In en, this message translates to:
  /// **'Never'**
  String get settingsResumeNever;

  /// Settings → Playback: the speed a video starts at.
  ///
  /// In en, this message translates to:
  /// **'Default speed'**
  String get settingsDefaultSpeed;

  /// Settings section for subtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get settingsSubtitles;

  /// Settings → Subtitles: whether subtitles show when a video opens.
  ///
  /// In en, this message translates to:
  /// **'Show subtitles'**
  String get settingsShowSubtitles;

  /// Hint under Show subtitles.
  ///
  /// In en, this message translates to:
  /// **'C switches them while you watch.'**
  String get settingsShowSubtitlesHint;

  /// Settings → Subtitles: load .srt and similar files from the video's folder.
  ///
  /// In en, this message translates to:
  /// **'Load subtitle files next to the video'**
  String get settingsSidecar;

  /// Hint under the sidecar setting.
  ///
  /// In en, this message translates to:
  /// **'Picks up .srt, .ass and .vtt files with the same name as the video.'**
  String get settingsSidecarHint;

  /// Settings → Subtitles: languages tried first, in order.
  ///
  /// In en, this message translates to:
  /// **'Preferred subtitle languages'**
  String get settingsSubtitleLangs;

  /// Settings → Audio: languages tried first, in order.
  ///
  /// In en, this message translates to:
  /// **'Preferred audio languages'**
  String get settingsAudioLangs;

  /// Hint under the preferred language lists.
  ///
  /// In en, this message translates to:
  /// **'Lume picks the first one a video has.'**
  String get settingsLangsHint;

  /// Button that adds a language to a preferred list.
  ///
  /// In en, this message translates to:
  /// **'Add language'**
  String get settingsAddLanguage;

  /// Screen-reader name of the button that takes a language off the list.
  ///
  /// In en, this message translates to:
  /// **'Remove {language}'**
  String settingsRemoveLanguage(String language);

  /// Settings → Subtitles: the size, colour and background of subtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitle look'**
  String get settingsSubtitleStyle;

  /// Hint under Subtitle look.
  ///
  /// In en, this message translates to:
  /// **'Also in the subtitle panel (G) while a video plays.'**
  String get settingsSubtitleStyleHint;

  /// Button that puts the subtitle look back to the default.
  ///
  /// In en, this message translates to:
  /// **'Reset look'**
  String get settingsResetStyle;

  /// Settings section for audio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get settingsAudio;

  /// Button that opens the equalizer.
  ///
  /// In en, this message translates to:
  /// **'Open equalizer'**
  String get settingsOpenEqualizer;

  /// Settings section for the music library folders.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get settingsLibrary;

  /// Settings → Library when no folder is watched.
  ///
  /// In en, this message translates to:
  /// **'No music folders yet.'**
  String get settingsNoFolders;

  /// Under a library folder that no longer exists, such as an unplugged drive.
  ///
  /// In en, this message translates to:
  /// **'Folder not found'**
  String get settingsFolderMissing;

  /// Screen-reader name of the button that stops watching a folder.
  ///
  /// In en, this message translates to:
  /// **'Remove {folder}'**
  String settingsRemoveFolder(String folder);

  /// Title of the dialog that confirms removing a library folder.
  ///
  /// In en, this message translates to:
  /// **'Remove {folder}?'**
  String settingsRemoveFolderTitle(String folder);

  /// Body of the remove-folder dialog.
  ///
  /// In en, this message translates to:
  /// **'Its songs leave your library. The files stay where they are.'**
  String get settingsRemoveFolderBody;

  /// Confirm button of the remove-folder dialog.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get settingsRemove;

  /// Button that scans the music folders again.
  ///
  /// In en, this message translates to:
  /// **'Rescan'**
  String get settingsRescan;

  /// Settings section with the version and licenses.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get settingsAbout;

  /// The app version in Settings → About.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// Button that opens the open-source licenses page.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get settingsLicenses;

  /// Button that opens the open-source licenses page.
  ///
  /// In en, this message translates to:
  /// **'View licenses'**
  String get settingsViewLicenses;

  /// Button that opens Lume's GitHub page.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get settingsSourceCode;

  /// Button that shows Lume's log files in the file manager.
  ///
  /// In en, this message translates to:
  /// **'Open log folder'**
  String get settingsOpenLogs;

  /// Settings → About: the row with the Open log folder button.
  ///
  /// In en, this message translates to:
  /// **'Log files'**
  String get settingsLogFiles;

  /// Toast when a folder or web page couldn't be opened.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open that.'**
  String get settingsCouldNotOpen;

  /// Button that puts every setting back to its default.
  ///
  /// In en, this message translates to:
  /// **'Reset to defaults'**
  String get settingsReset;

  /// Title of the dialog that confirms Reset to defaults.
  ///
  /// In en, this message translates to:
  /// **'Reset every setting?'**
  String get settingsResetTitle;

  /// Body of the Reset to defaults dialog.
  ///
  /// In en, this message translates to:
  /// **'Playback, subtitles, audio, music and the equalizer go back to their defaults. Your library, playlists and OpenSubtitles sign-in stay.'**
  String get settingsResetBody;

  /// Toast after Reset to defaults.
  ///
  /// In en, this message translates to:
  /// **'Settings are back to their defaults.'**
  String get settingsResetDone;

  /// Toast when Reset to defaults failed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reset the settings.'**
  String get settingsResetFailed;

  /// Screen reader label of the Now Playing view.
  ///
  /// In en, this message translates to:
  /// **'Now Playing'**
  String get nowPlayingTitle;

  /// Tooltip on the mini bar's art and song name, which open Now Playing.
  ///
  /// In en, this message translates to:
  /// **'Open Now Playing'**
  String get nowPlayingOpen;

  /// Heading beside the close button at the top left of Now Playing.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get nowPlayingHeading;

  /// Button that closes Now Playing, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Close (Esc)'**
  String get nowPlayingClose;

  /// Now Playing volume icon tooltip when sound is on.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get nowPlayingMute;

  /// Now Playing volume icon tooltip when muted.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get nowPlayingUnmute;

  /// Mini bar lyrics button tooltip while the lyrics show; mod is Ctrl or ⌘.
  ///
  /// In en, this message translates to:
  /// **'Close lyrics ({mod}+L)'**
  String miniBarCloseLyrics(String mod);

  /// Now Playing tab with the song's lyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get nowPlayingLyricsTab;

  /// Now Playing tab with the queue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get nowPlayingQueueTab;

  /// Lyrics tab while the lookup runs.
  ///
  /// In en, this message translates to:
  /// **'Looking for lyrics…'**
  String get lyricsLoading;

  /// Lyrics tab when no source has lyrics for the song.
  ///
  /// In en, this message translates to:
  /// **'No lyrics found'**
  String get lyricsNone;

  /// Under 'No lyrics found'.
  ///
  /// In en, this message translates to:
  /// **'Lume looked in the song\'s tags, for a .lrc file beside it, and on LRCLIB.'**
  String get lyricsNoneHint;

  /// Under 'No lyrics found' when LRCLIB couldn't be reached.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again, or add a lyrics file.'**
  String get lyricsOffline;

  /// Button that looks for lyrics again, LRCLIB included.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get lyricsRetry;

  /// Heading on the Lyrics tab when the online lyrics service didn't answer.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach the lyrics service'**
  String get lyricsOfflineTitle;

  /// Button on the Lyrics tab: pick a .lrc or .txt file with the song's words.
  ///
  /// In en, this message translates to:
  /// **'Add lyrics file'**
  String get lyricsAddFile;

  /// Name of the file type filter in the open dialog for lyrics files.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get lyricsFileFilter;

  /// Toast when a picked lyrics file is empty or can't be read.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t read that lyrics file'**
  String get lyricsAddFailed;

  /// Tooltip on the … button beside the song's name in Now Playing.
  ///
  /// In en, this message translates to:
  /// **'More for this song'**
  String get nowPlayingMore;

  /// Lyrics tab for a song without words.
  ///
  /// In en, this message translates to:
  /// **'Instrumental'**
  String get lyricsInstrumental;

  /// Under 'Instrumental'.
  ///
  /// In en, this message translates to:
  /// **'This song has no words.'**
  String get lyricsInstrumentalHint;

  /// Small credit under the lyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics from the song\'s tags'**
  String get lyricsFromEmbedded;

  /// Small credit under the lyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics from a .lrc file'**
  String get lyricsFromFile;

  /// Small credit under the lyrics.
  ///
  /// In en, this message translates to:
  /// **'Lyrics from LRCLIB'**
  String get lyricsFromLrclib;

  /// Screen reader hint on a synced lyrics line; a click seeks there.
  ///
  /// In en, this message translates to:
  /// **'Play from here'**
  String get lyricsLineHint;

  /// Note when N opens the next video in the folder.
  ///
  /// In en, this message translates to:
  /// **'Next: {name}'**
  String osdNextVideo(String name);

  /// Note when Shift+N opens the previous video in the folder.
  ///
  /// In en, this message translates to:
  /// **'Previous: {name}'**
  String osdPreviousVideo(String name);

  /// Note when N is pressed on the last video.
  ///
  /// In en, this message translates to:
  /// **'Last video in this folder'**
  String get osdLastInFolder;

  /// Note when Shift+N is pressed on the first video.
  ///
  /// In en, this message translates to:
  /// **'First video in this folder'**
  String get osdFirstInFolder;

  /// Toast after S saves a screenshot.
  ///
  /// In en, this message translates to:
  /// **'Screenshot saved'**
  String get screenshotSaved;

  /// Button on the screenshot toast.
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get screenshotShowInFolder;

  /// Toast when a screenshot can't be saved.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the screenshot'**
  String get screenshotFailed;

  /// Video right-click menu: subtitle tracks.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get videoMenuSubtitles;

  /// Video right-click menu: audio tracks.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get videoMenuAudio;

  /// Video right-click menu: playback speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get videoMenuSpeed;

  /// Video right-click menu: save a screenshot.
  ///
  /// In en, this message translates to:
  /// **'Screenshot'**
  String get videoMenuScreenshot;

  /// Video right-click menu: subtitles off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get videoMenuOff;

  /// Video right-click menu: the video has no such tracks.
  ///
  /// In en, this message translates to:
  /// **'None in this video'**
  String get videoMenuNone;

  /// Video right-click menu: one speed.
  ///
  /// In en, this message translates to:
  /// **'{speed}×'**
  String videoMenuSpeedValue(String speed);

  /// Video right-click menu: go fullscreen (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get videoMenuFullscreen;

  /// Video right-click menu: leave fullscreen (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Exit fullscreen'**
  String get videoMenuExitFullscreen;

  /// Video right-click menu: shrink into the mini-player (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Mini-player'**
  String get videoMenuMiniPlayer;

  /// Video right-click menu: keep the window over others (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Always on top'**
  String get videoMenuAlwaysOnTop;

  /// Video right-click menu: opens the panel's Sync to audio page (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Sync subtitles to audio'**
  String get videoMenuSyncToAudio;

  /// Video right-click menu: shows the video file in the file manager (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get videoMenuShowInFolder;

  /// Control bar tooltip: the video before this one in its folder (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Previous video (Shift+N)'**
  String get playerPreviousVideo;

  /// Control bar tooltip: the video after this one in its folder (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Next video (N)'**
  String get playerNextVideo;

  /// End screen: play the video again from the start (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get endReplay;

  /// End screen: open the next episode now (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Next episode'**
  String get endNextEpisode;

  /// End screen: open the next video in the folder (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Next video'**
  String get endNextVideo;

  /// End screen: the next episode starts by itself after a countdown (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Starts in {seconds} s'**
  String endUpNext(int seconds);

  /// End screen: over the name of the video that starts next (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get endUpNextLabel;

  /// End screen: over the name of the video that ended, when nothing follows it (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get endFinished;

  /// End screen: stop the next episode from starting by itself (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get endCancel;

  /// Note when B is pressed but the video has one audio track (UX-03).
  ///
  /// In en, this message translates to:
  /// **'Only one audio track'**
  String get osdOneAudioTrack;

  /// Note when B is pressed but the video has no sound (UX-03).
  ///
  /// In en, this message translates to:
  /// **'No audio track'**
  String get osdNoAudioTrack;

  /// Settings → Appearance (P8-07).
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsAppearance;

  /// Settings section: audio output, languages, equalizer, and music playback (UX-11).
  ///
  /// In en, this message translates to:
  /// **'Audio & music'**
  String get settingsAudioMusic;

  /// Settings section: theme, version, links and Reset all settings (UX-11).
  ///
  /// In en, this message translates to:
  /// **'Appearance & about'**
  String get settingsAppearanceAbout;

  /// Settings button that puts every setting back to its default.
  ///
  /// In en, this message translates to:
  /// **'Reset all settings'**
  String get settingsResetAll;

  /// Button beside Reset all settings.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get settingsResetShort;

  /// Under Reset all settings: what it keeps.
  ///
  /// In en, this message translates to:
  /// **'Your library, playlists and OpenSubtitles sign-in stay.'**
  String get settingsResetAllHint;

  /// Settings → Audio & music: where sound plays.
  ///
  /// In en, this message translates to:
  /// **'Output device'**
  String get settingsOutput;

  /// Under Output device.
  ///
  /// In en, this message translates to:
  /// **'System default follows the device your computer uses.'**
  String get settingsOutputHint;

  /// Output device choice that follows the system (mpv auto).
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsOutputDefault;

  /// A saved output device that isn't there now.
  ///
  /// In en, this message translates to:
  /// **'{name} (not connected)'**
  String settingsOutputGone(String name);

  /// Settings → Library: how much music is in the library.
  ///
  /// In en, this message translates to:
  /// **'{songs, plural, =1{1 song} other{{songs} songs}} in {albums, plural, =1{1 album} other{{albums} albums}}'**
  String settingsLibrarySummary(int songs, int albums);

  /// Settings → Library: when the folders were last read, like 'Today, 02:14'.
  ///
  /// In en, this message translates to:
  /// **'Last scanned {when}'**
  String settingsLastScan(String when);

  /// Settings → Library: the folders were never read.
  ///
  /// In en, this message translates to:
  /// **'Not scanned yet'**
  String get settingsNeverScanned;

  /// Settings → Subtitles: the part with size, colour, outline, background and position.
  ///
  /// In en, this message translates to:
  /// **'Look'**
  String get settingsSubtitleLook;

  /// Sample line in the subtitle look preview.
  ///
  /// In en, this message translates to:
  /// **'This is how subtitles will look'**
  String get settingsSubtitlePreview;

  /// Settings → About row that opens the list of keyboard shortcuts.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get settingsShortcuts;

  /// Button that opens the keyboard shortcuts list.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get settingsShortcutsShow;

  /// Settings → About row title for new versions.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get settingsUpdates;

  /// Under Updates.
  ///
  /// In en, this message translates to:
  /// **'New versions are on the releases page.'**
  String get settingsUpdatesHint;

  /// Button that opens Lume's releases page in the browser.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get settingsCheckUpdates;

  /// Settings → Accounts: note at the top when no OpenSubtitles API key is set.
  ///
  /// In en, this message translates to:
  /// **'Online subtitles need an API key. Add one below to search and download.'**
  String get osKeyMissingNote;

  /// Title of the keyboard shortcuts list.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get shortcutsTitle;

  /// Group in the shortcuts list.
  ///
  /// In en, this message translates to:
  /// **'Anywhere'**
  String get shortcutsGlobal;

  /// Group in the shortcuts list.
  ///
  /// In en, this message translates to:
  /// **'Video player'**
  String get shortcutsVideo;

  /// Group in the shortcuts list.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get shortcutsMusic;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Open a file'**
  String get shortcutOpen;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Search everything'**
  String get shortcutSearch;

  /// Shortcut action: Ctrl+1 to 4.
  ///
  /// In en, this message translates to:
  /// **'Home, Songs, Albums, Artists'**
  String get shortcutPages;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get shortcutSettings;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get shortcutQueue;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the sidebar'**
  String get shortcutSidebar;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Back, forward'**
  String get shortcutBackForward;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get shortcutQuit;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Play or pause'**
  String get shortcutPlayPause;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Back or ahead one seek step'**
  String get shortcutSeek;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Back or ahead 60 seconds'**
  String get shortcutSeekLong;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Jump to 0% to 90%'**
  String get shortcutJump;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'One frame back or ahead (paused)'**
  String get shortcutFrame;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Volume up or down'**
  String get shortcutVolume;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get shortcutMute;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get shortcutFullscreen;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Subtitles on or off'**
  String get shortcutSubtitles;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Next subtitle track'**
  String get shortcutSubtitleTrack;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Next audio track'**
  String get shortcutAudioTrack;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Subtitles 0.1 s earlier or later'**
  String get shortcutSubtitleOffset;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Slower, faster, normal speed'**
  String get shortcutSpeed;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Screenshot'**
  String get shortcutScreenshot;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Mini player'**
  String get shortcutMiniPlayer;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Next or previous video'**
  String get shortcutNextFile;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Settings panel'**
  String get shortcutPanel;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Next or previous song'**
  String get shortcutTrack;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shortcutShuffle;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Repeat'**
  String get shortcutRepeat;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Lyrics'**
  String get shortcutLyrics;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Equalizer'**
  String get shortcutEqualizer;

  /// Shortcut action.
  ///
  /// In en, this message translates to:
  /// **'Pick every song in the list'**
  String get shortcutPickAll;

  /// Settings → Appearance (P8-07).
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsTheme;

  /// Settings → Appearance (P8-07).
  ///
  /// In en, this message translates to:
  /// **'Videos always play on a dark screen.'**
  String get settingsThemeHint;

  /// Settings → Appearance (P8-07).
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// Settings → Appearance (P8-07).
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// Settings → Appearance (P8-07).
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// Sidebar group of video pages.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get navWatch;

  /// Sidebar group of music pages.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get navListen;

  /// Toolbar button that opens the command palette (D-06).
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get paletteButton;

  /// Hint in the command palette's search box.
  ///
  /// In en, this message translates to:
  /// **'Search videos, music, pages and actions'**
  String get paletteHint;

  /// Command palette group: searches the user chose a result from before.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get paletteRecentSearches;

  /// Command palette group: places in the app.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get palettePages;

  /// Command palette group: things the app can do.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get paletteActions;

  /// Command palette group: recent videos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get paletteVideos;

  /// Command palette group: folders recent videos are in.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get paletteFolders;

  /// Command palette action that shows the file dialog.
  ///
  /// In en, this message translates to:
  /// **'Open file'**
  String get paletteOpenFile;

  /// Command palette action that adds a folder to the music library.
  ///
  /// In en, this message translates to:
  /// **'Add music folder'**
  String get paletteAddMusicFolder;

  /// Command palette action that collapses or opens the sidebar.
  ///
  /// In en, this message translates to:
  /// **'Show or hide the sidebar'**
  String get paletteToggleSidebar;

  /// Command palette action that switches to the dark theme.
  ///
  /// In en, this message translates to:
  /// **'Theme: Dark'**
  String get paletteThemeDark;

  /// Command palette action that switches to the light theme.
  ///
  /// In en, this message translates to:
  /// **'Theme: Light'**
  String get paletteThemeLight;

  /// Command palette action that follows the system theme.
  ///
  /// In en, this message translates to:
  /// **'Theme: Follow system'**
  String get paletteThemeSystem;

  /// Command palette action: plays the songs after this one in a random order.
  ///
  /// In en, this message translates to:
  /// **'Turn shuffle on'**
  String get paletteShuffleOn;

  /// Command palette action: puts the queue back in its own order.
  ///
  /// In en, this message translates to:
  /// **'Turn shuffle off'**
  String get paletteShuffleOff;

  /// Command palette action: plays the whole queue again when it ends.
  ///
  /// In en, this message translates to:
  /// **'Repeat all songs'**
  String get paletteRepeatAll;

  /// Command palette action: plays the same song again.
  ///
  /// In en, this message translates to:
  /// **'Repeat this song'**
  String get paletteRepeatOne;

  /// Command palette action: stops repeating.
  ///
  /// In en, this message translates to:
  /// **'Turn repeat off'**
  String get paletteRepeatOff;

  /// Command palette action: pauses after this many minutes.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer: {minutes} min'**
  String paletteSleepIn(int minutes);

  /// Command palette action: pauses when the current file ends.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer: end of this video or song'**
  String get paletteSleepEndOfFile;

  /// Command palette action shown while a sleep timer runs.
  ///
  /// In en, this message translates to:
  /// **'Turn off sleep timer'**
  String get paletteSleepOff;

  /// Second line of a single setting in the command palette: the settings page it is on.
  ///
  /// In en, this message translates to:
  /// **'Settings · {page}'**
  String paletteSettingWhere(String page);

  /// Command palette name for the music and video folder lists on the Library settings page.
  ///
  /// In en, this message translates to:
  /// **'Library folders'**
  String get settingsLibraryFolders;

  /// Command palette footer, after the up and down key caps.
  ///
  /// In en, this message translates to:
  /// **'to move'**
  String get paletteMove;

  /// Command palette footer, after the Enter key cap.
  ///
  /// In en, this message translates to:
  /// **'to choose'**
  String get paletteChoose;

  /// Command palette footer, after the Esc key cap.
  ///
  /// In en, this message translates to:
  /// **'to close'**
  String get paletteClose;

  /// Tooltip on the toolbar search button, with its shortcut.
  ///
  /// In en, this message translates to:
  /// **'Search Lume ({shortcut})'**
  String paletteButtonTooltip(String shortcut);

  /// Toolbar button that goes to the page shown before (D-05).
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get navBack;

  /// Toolbar button that goes forward again after Back (D-05).
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get navForward;

  /// Sidebar toggle tooltip while the sidebar is open.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get sidebarCollapse;

  /// Sidebar toggle tooltip while the sidebar is collapsed.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get sidebarExpand;

  /// Plus button next to the sidebar's Playlists heading.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get sidebarNewPlaylist;

  /// Tooltip on the right panel's close button (D-07).
  ///
  /// In en, this message translates to:
  /// **'Close panel'**
  String get rightPanelClose;

  /// Screen reader label on the right panel's resize edge (D-07).
  ///
  /// In en, this message translates to:
  /// **'Drag to resize the panel'**
  String get rightPanelResize;

  /// Screen reader label on a Songs table column edge (D-09).
  ///
  /// In en, this message translates to:
  /// **'Drag to resize the column'**
  String get songsResizeColumn;

  /// Songs table density choice in the sort menu (D-09).
  ///
  /// In en, this message translates to:
  /// **'Comfortable rows'**
  String get songsComfortable;

  /// Songs table density choice in the sort menu (D-09).
  ///
  /// In en, this message translates to:
  /// **'Compact rows'**
  String get songsCompact;

  /// Tooltip and label of the sidebar's resize edge.
  ///
  /// In en, this message translates to:
  /// **'Drag to resize the sidebar'**
  String get sidebarResize;

  /// Video menu item: play from where it stopped.
  ///
  /// In en, this message translates to:
  /// **'Resume from {time}'**
  String videoResumeFrom(String time);

  /// Video menu item for a video with nothing to resume.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get videoPlay;

  /// Video menu item: play from the beginning, keeping history.
  ///
  /// In en, this message translates to:
  /// **'Play from the start'**
  String get videoPlayFromStart;

  /// Video menu item.
  ///
  /// In en, this message translates to:
  /// **'Mark as watched'**
  String get videoMarkWatched;

  /// Video menu item.
  ///
  /// In en, this message translates to:
  /// **'Mark as unwatched'**
  String get videoMarkUnwatched;

  /// Video menu item: hides it from the Continue row, History keeps it.
  ///
  /// In en, this message translates to:
  /// **'Remove from Continue watching'**
  String get videoRemoveContinue;

  /// Video menu item for a moved or deleted file: pick where it is now.
  ///
  /// In en, this message translates to:
  /// **'Locate file…'**
  String get videoLocate;

  /// Toast when the picked file is a different video.
  ///
  /// In en, this message translates to:
  /// **'That file isn’t {title}. Pick the moved copy of the same video.'**
  String videoLocateWrong(String title);

  /// Video menu item that shows a dialog about the file.
  ///
  /// In en, this message translates to:
  /// **'File details'**
  String get videoDetails;

  /// Row in the file details dialog.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get videoDetailsLocation;

  /// Row in the file details dialog.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get videoDetailsSize;

  /// Row in the file details dialog.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get videoDetailsLength;

  /// Row in the file details dialog.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get videoDetailsProgress;

  /// Row in the file details dialog.
  ///
  /// In en, this message translates to:
  /// **'Last watched'**
  String get videoDetailsLastWatched;

  /// Value in the file details dialog when it is not known.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get videoDetailsUnknown;

  /// Button that closes the file details dialog.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get videoDetailsClose;

  /// File size in megabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String videoSizeMegabytes(String size);

  /// File size in gigabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} GB'**
  String videoSizeGigabytes(String size);

  /// Heading over the music folders in Settings → Library.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get settingsMusicFolders;

  /// Heading over the video folders in Settings → Library (V-06).
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get settingsVideoFolders;

  /// Settings → Library with no video folder.
  ///
  /// In en, this message translates to:
  /// **'No video folders yet. Add one and Lume sorts it into movies, shows and other videos.'**
  String get settingsNoVideoFolders;

  /// Body of the dialog that asks before a video folder is removed.
  ///
  /// In en, this message translates to:
  /// **'Its videos leave your library. The files and what you watched stay.'**
  String get settingsRemoveVideoFolderBody;

  /// How many videos the library holds, beside the video folders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 video} other{{count} videos}}'**
  String settingsVideoCount(int count);

  /// Shown while the video folders are scanned.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get settingsVideoScanning;

  /// Sidebar: the films in the video folders (V-07).
  ///
  /// In en, this message translates to:
  /// **'Movies'**
  String get navMovies;

  /// Sidebar: videos that are neither films nor episodes (V-07).
  ///
  /// In en, this message translates to:
  /// **'Other videos'**
  String get navOtherVideos;

  /// How many films the Movies page has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 film} other{{count} films}}'**
  String libraryFilmCount(int count);

  /// How many videos the Other videos page has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 video} other{{count} videos}}'**
  String libraryVideoCount(int count);

  /// The count and the folder they live in, like "12 films in ~/Videos/Movies".
  ///
  /// In en, this message translates to:
  /// **'{things} in {folder}'**
  String libraryInFolder(String things, String folder);

  /// How many are started and not finished.
  ///
  /// In en, this message translates to:
  /// **'{count} in progress'**
  String libraryInProgressCount(int count);

  /// Library filter: never started.
  ///
  /// In en, this message translates to:
  /// **'Not watched'**
  String get libraryNotWatched;

  /// Spoken on a watched library card.
  ///
  /// In en, this message translates to:
  /// **'Watched'**
  String get libraryWatched;

  /// Tooltip on the library sort menu.
  ///
  /// In en, this message translates to:
  /// **'Sort'**
  String get librarySort;

  /// Library order.
  ///
  /// In en, this message translates to:
  /// **'Recently watched'**
  String get librarySortRecentlyWatched;

  /// Library order.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get librarySortTitle;

  /// Library order: newest year first.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get librarySortYear;

  /// Library order.
  ///
  /// In en, this message translates to:
  /// **'Recently added'**
  String get librarySortRecentlyAdded;

  /// Library empty state when no folder is watched.
  ///
  /// In en, this message translates to:
  /// **'No video folders yet'**
  String get libraryNoFolders;

  /// Under libraryNoFolders.
  ///
  /// In en, this message translates to:
  /// **'Add a folder of films and shows, and Lume sorts it into movies, shows and other videos.'**
  String get libraryNoFoldersBody;

  /// Opens Settings, Library.
  ///
  /// In en, this message translates to:
  /// **'Add a video folder'**
  String get libraryAddFolder;

  /// Movies empty state.
  ///
  /// In en, this message translates to:
  /// **'No films in your video folders'**
  String get libraryNoMovies;

  /// Under libraryNoMovies.
  ///
  /// In en, this message translates to:
  /// **'A film needs its year in the file name, like Arrival (2016).mkv.'**
  String get libraryNoMoviesBody;

  /// Other videos empty state.
  ///
  /// In en, this message translates to:
  /// **'No other videos'**
  String get libraryNoOther;

  /// Under libraryNoOther.
  ///
  /// In en, this message translates to:
  /// **'Clips without a year or an episode number show here.'**
  String get libraryNoOtherBody;

  /// When a filter leaves no videos.
  ///
  /// In en, this message translates to:
  /// **'Nothing here with this filter.'**
  String get libraryNoMatch;

  /// Title of Watch home: Continue watching, Next episode and Added lately (V-09).
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get watchTitle;

  /// Watch home heading: the next episode of each show being watched.
  ///
  /// In en, this message translates to:
  /// **'Next episode'**
  String get watchNextEpisode;

  /// Watch home heading: videos the folders gained lately that were not played yet.
  ///
  /// In en, this message translates to:
  /// **'Added lately'**
  String get watchAddedLately;

  /// Under a Next episode card: the next episode is in the same season.
  ///
  /// In en, this message translates to:
  /// **'New episode'**
  String get watchNewEpisode;

  /// Under a Next episode card: the next episode starts a new season.
  ///
  /// In en, this message translates to:
  /// **'Next season'**
  String get watchNextSeason;

  /// Watch home when nothing is unfinished, next or new.
  ///
  /// In en, this message translates to:
  /// **'You’re all caught up. New videos in your folders show up here.'**
  String get watchCaughtUp;

  /// Sidebar: the shows in the video folders (V-08).
  ///
  /// In en, this message translates to:
  /// **'Shows'**
  String get navShows;

  /// How many shows the Shows page has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 show} other{{count} shows}}'**
  String libraryShowCount(int count);

  /// How many seasons a show has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 season} other{{count} seasons}}'**
  String librarySeasonCount(int count);

  /// How many episodes a show has.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode} other{{count} episodes}}'**
  String libraryEpisodeCount(int count);

  /// How many of a show's episodes were watched.
  ///
  /// In en, this message translates to:
  /// **'{watched} of {total} watched'**
  String libraryWatchedOf(int watched, int total);

  /// A show whose every episode was watched.
  ///
  /// In en, this message translates to:
  /// **'All watched'**
  String get libraryAllWatched;

  /// Shows empty state.
  ///
  /// In en, this message translates to:
  /// **'No shows in your video folders'**
  String get libraryNoShows;

  /// Under libraryNoShows.
  ///
  /// In en, this message translates to:
  /// **'An episode needs its season and number in the file name, like Harbor Lights S01E04.mkv.'**
  String get libraryNoShowsBody;

  /// On a show card: the episode to watch next, like "Next: S1 E4".
  ///
  /// In en, this message translates to:
  /// **'Next: {episode}'**
  String showNextChip(String episode);

  /// A show page whose show was removed.
  ///
  /// In en, this message translates to:
  /// **'This show is no longer in your video folders'**
  String get showGone;

  /// Heading over a season's episodes.
  ///
  /// In en, this message translates to:
  /// **'Season {season}'**
  String showSeason(int season);

  /// Small label over a show's title.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get showLabel;

  /// Show page button for an unfinished episode, like "Resume S1 E3".
  ///
  /// In en, this message translates to:
  /// **'Resume {episode}'**
  String showResume(String episode);

  /// Show page button, like "Play S1 E4".
  ///
  /// In en, this message translates to:
  /// **'Play {episode}'**
  String showPlay(String episode);

  /// Beside the episode to watch next.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get showUpNext;

  /// An episode's name on a show page.
  ///
  /// In en, this message translates to:
  /// **'Episode {number}'**
  String showEpisode(int number);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
