// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Lume Video Player';

  @override
  String get navHome => 'Home';

  @override
  String get navMusic => 'Music';

  @override
  String get navSettings => 'Settings';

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
  String get miniPlayerRestore => 'Back to full window (P)';

  @override
  String get miniPlayerClose => 'Close';

  @override
  String get playerSubtitles => 'Subtitles';

  @override
  String get playerSettings => 'Settings (G)';

  @override
  String get playerFullscreen => 'Fullscreen (F)';

  @override
  String get playerExitFullscreen => 'Exit fullscreen (F)';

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
  String get openFileFilterSubtitles => 'Subtitles';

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
    return 'Stopped at $time';
  }

  @override
  String get recentWatched => 'Watched';

  @override
  String get recentPlay => 'Play';

  @override
  String get homeWelcome => 'Drop a video anywhere here, or open one.';

  @override
  String get homeWelcomeMusic =>
      'Music lives in its own library. Add a folder and Lume keeps it up to date.';

  @override
  String get homeAddMusicFolder => 'Add music folder';

  @override
  String videoEpisode(int season, int episode) {
    return 'S$season E$episode';
  }

  @override
  String videoEpisodeOnly(int episode) {
    return 'Episode $episode';
  }

  @override
  String videoToday(String time) {
    return 'Today, $time';
  }

  @override
  String get videoYesterday => 'Yesterday';

  @override
  String videoLengthHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String videoLengthMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get historyTitle => 'History';

  @override
  String get historyAll => 'All';

  @override
  String get historyInProgress => 'In progress';

  @override
  String get historyWatched => 'Watched';

  @override
  String get historySearch => 'Search history';

  @override
  String get historyToday => 'Today';

  @override
  String get historyYesterday => 'Yesterday';

  @override
  String get historyThisWeek => 'Earlier this week';

  @override
  String get historyOlder => 'Older';

  @override
  String get historyProgress => 'Progress';

  @override
  String get historyLastWatched => 'Last watched';

  @override
  String get historyLength => 'Length';

  @override
  String get historyNotStarted => 'Not started';

  @override
  String historySeeAll(int count) {
    return 'See all $count';
  }

  @override
  String get historyEmpty => 'Nothing here yet.';

  @override
  String historyNoMatch(String query) {
    return 'No videos match “$query”.';
  }

  @override
  String historyMore(String title) {
    return 'More for $title';
  }

  @override
  String historyPlay(String title) {
    return 'Play $title';
  }

  @override
  String get recentContinue => 'Continue watching';

  @override
  String get recentEarlier => 'Earlier';

  @override
  String recentMinutesLeft(int minutes) {
    return '$minutes min left';
  }

  @override
  String recentHoursLeft(int hours, int minutes) {
    return '$hours h $minutes min left';
  }

  @override
  String recentSeries(int count, int watched) {
    return '$count episodes, $watched watched';
  }

  @override
  String get recentRemove => 'Remove from history';

  @override
  String get recentShowInFolder => 'Show in folder';

  @override
  String get recentRevealFailed => 'The folder couldn\'t be opened.';

  @override
  String get playerCantPlay => 'Lume can\'t play this file';

  @override
  String get playerCantPlayBody =>
      'It may be damaged, cut short, or in a format Lume doesn\'t support.';

  @override
  String get playerOpenAnother => 'Open another file';

  @override
  String get playerBackHome => 'Back to Home';

  @override
  String get recentMissing => 'File not found';

  @override
  String recentMissingToast(String title) {
    return '$title was moved or deleted.';
  }

  @override
  String get recentRemoveShort => 'Remove';

  @override
  String osdVolume(String percent) {
    return 'Volume $percent%';
  }

  @override
  String get osdMuted => 'Muted';

  @override
  String osdSpeed(String speed) {
    return 'Speed ${speed}x';
  }

  @override
  String osdForward(String seconds) {
    return 'Forward ${seconds}s';
  }

  @override
  String osdBack(String seconds) {
    return 'Back ${seconds}s';
  }

  @override
  String osdJump(String time) {
    return 'Jump to $time';
  }

  @override
  String osdSubtitleOffset(String offset) {
    return 'Subtitle offset ${offset}s';
  }

  @override
  String get osdSubtitlesOn => 'Subtitles on';

  @override
  String get osdSubtitlesOff => 'Subtitles off';

  @override
  String get osdNoSubtitles => 'No subtitles';

  @override
  String osdSubtitleTrack(String name) {
    return 'Subtitles: $name';
  }

  @override
  String osdAudioTrack(String name) {
    return 'Audio: $name';
  }

  @override
  String osdTrackUnnamed(String number) {
    return 'Track $number';
  }

  @override
  String get osdFrameStep => 'Frame step';

  @override
  String get panelTitle => 'Player settings';

  @override
  String get panelBack => 'Back';

  @override
  String panelResetTo(String value) {
    return 'Reset to $value';
  }

  @override
  String get panelPlaybackSettings => 'Playback settings';

  @override
  String get panelSubtitleSettings => 'Subtitle style';

  @override
  String get panelSubtitles => 'Subtitles';

  @override
  String get panelAudio => 'Audio';

  @override
  String get panelSpeed => 'Speed';

  @override
  String get panelZoom => 'Zoom';

  @override
  String get panelOff => 'Off';

  @override
  String get panelNoAudio => 'None';

  @override
  String get panelZoomOriginal => 'Original';

  @override
  String get panelSleepTimer => 'Sleep timer';

  @override
  String get panelEnableSubtitles => 'Enable subtitles';

  @override
  String panelSpeedValue(String speed) {
    return '${speed}x';
  }

  @override
  String get panelZoomFill => 'Fill';

  @override
  String get panelZoomStretch => 'Stretch';

  @override
  String get panelVolumeBoost => 'Volume boost';

  @override
  String get panelModifyColors => 'Modify colors';

  @override
  String get panelCustomSpeedHint => 'Double-click to type a speed';

  @override
  String get panelCustomSpeedLabel => 'Custom speed, 0.1 to 4';

  @override
  String panelPercent(String value) {
    return '$value%';
  }

  @override
  String get panelBrightness => 'Brightness';

  @override
  String get panelContrast => 'Contrast';

  @override
  String get panelSaturation => 'Saturation';

  @override
  String get panelHue => 'Hue';

  @override
  String get panelResetAll => 'Reset all';

  @override
  String panelDegrees(String value) {
    return '$value°';
  }

  @override
  String get panelAudioDelay => 'Audio delay';

  @override
  String get panelAudioDelayHint => 'Sound before the picture? Use +.';

  @override
  String panelAudioDelayStep(String value) {
    return 'Change by $value';
  }

  @override
  String get panelReset => 'Reset';

  @override
  String get panelThisOutput => 'This output';

  @override
  String get panelThisVideo => 'This video';

  @override
  String get panelOnlyThisVideo => 'Only this video';

  @override
  String panelAudioDelayTotal(String value) {
    return 'Total $value';
  }

  @override
  String osdOutputDelay(String output, String value) {
    return '$output: audio $value';
  }

  @override
  String get panelSystemDefault => 'System default';

  @override
  String panelSleepMinutes(String minutes) {
    return '$minutes min';
  }

  @override
  String get panelSleepEndOfFile => 'End of file';

  @override
  String get panelSleepHint =>
      'The sound fades out over the last 10 seconds, then the video pauses.';

  @override
  String get osdSleepPaused => 'Sleep timer paused the video';

  @override
  String get panelCustomize => 'Customize';

  @override
  String get panelSubtitleStyle => 'Subtitle style';

  @override
  String get panelSubtitleSample => 'This is how subtitles will look';

  @override
  String get panelSubtitleSize => 'Size';

  @override
  String get panelSubtitleColor => 'Color';

  @override
  String get panelSubtitleOutline => 'Outline';

  @override
  String get panelSubtitleBackground => 'Background';

  @override
  String get panelSubtitleOpacity => 'Background opacity';

  @override
  String get panelSubtitlePosition => 'Position';

  @override
  String get panelAssOverride => 'Override ASS styles';

  @override
  String get panelAssOverrideHint =>
      'Off: styled (ASS) subtitles keep their own look.';

  @override
  String get colorWhite => 'White';

  @override
  String get colorYellow => 'Yellow';

  @override
  String get colorCyan => 'Cyan';

  @override
  String get colorGreen => 'Green';

  @override
  String get colorPink => 'Pink';

  @override
  String get panelUploadSubtitle => 'Upload subtitle file';

  @override
  String get panelSyncSubtitle => 'Sync subtitle to audio';

  @override
  String get panelSyncToAudio => 'Sync to audio';

  @override
  String get panelSyncIntro =>
      'Subtitles out of sync? We\'ll line them up for you.';

  @override
  String get panelSubtitleOffset => 'Subtitle offset';

  @override
  String panelSubtitleOffsetStep(String step) {
    return 'Shift subtitles ${step}s';
  }

  @override
  String get panelLineHeardNow => 'Line heard now';

  @override
  String get panelLineHeardNowTooltip =>
      'Press as you hear a line. The line on screen, or the next one, moves to now.';

  @override
  String get panelStartSync => 'Start sync';

  @override
  String get panelDeepSync => 'Deep sync';

  @override
  String get panelDeepSyncTooltip =>
      'Slower. Also handles ad breaks and cut scenes.';

  @override
  String get panelSyncing => 'Lining up subtitles…';

  @override
  String panelSyncReading(int percent) {
    return 'Listening to the film… $percent%';
  }

  @override
  String get panelSyncMatching => 'Matching lines to speech…';

  @override
  String get syncStretched =>
      'Subtitles synced. They were timed for another frame rate, so Lume stretched them to fit.';

  @override
  String get panelDeepSyncing => 'Deep sync running…';

  @override
  String get panelSyncCancel => 'Cancel';

  @override
  String syncShifted(String shift) {
    return 'Subtitles shifted by ${shift}s';
  }

  @override
  String get syncDone => 'Subtitles synced';

  @override
  String get syncFailed => 'Couldn\'t sync these subtitles.';

  @override
  String get syncNoMatch =>
      'These subtitles don\'t match the speech. They may be for another version of the video.';

  @override
  String get syncTryDeep => 'Try Deep sync';

  @override
  String get syncAdjustManually => 'Adjust manually';

  @override
  String get syncImageSubtitles =>
      'Can\'t auto-sync image subtitles. Use the offset buttons.';

  @override
  String get syncNoSubtitle => 'Pick a subtitle to sync first.';

  @override
  String get syncToolsMissing =>
      'The sync tools are missing from this install.';

  @override
  String get panelSyncKeysHint =>
      'Z / X move subtitles 0.1s, Shift + Z / X move 1s. Saved for this video.';

  @override
  String get panelSearchOnline => 'Search online';

  @override
  String get panelNoSubtitleTracks => 'This video has no subtitles';

  @override
  String get panelSearchSubtitles => 'Find a language';

  @override
  String get onlineHeader => 'Online';

  @override
  String get onlineHeaderByName => 'Online, matched by name';

  @override
  String get onlineSearching => 'Searching online…';

  @override
  String get onlineNone => 'No subtitles found online';

  @override
  String get onlineOffline => 'You\'re offline';

  @override
  String get onlineNeedsKey => 'Online search needs an OpenSubtitles API key';

  @override
  String get onlineSignInAgain => 'Sign in to OpenSubtitles again';

  @override
  String get onlineBusy => 'OpenSubtitles is busy. Try again in a moment.';

  @override
  String get onlineFailed => 'Couldn\'t search online';

  @override
  String get onlineRetry => 'Retry';

  @override
  String get panelAddKey => 'Add key';

  @override
  String get panelAddKeyTitle => 'OpenSubtitles API key';

  @override
  String onlineQuota(String time) {
    return 'Download limit reached. Resets at $time. Sign in for more.';
  }

  @override
  String get onlineQuotaNoTime => 'Download limit reached. Sign in for more.';

  @override
  String get onlineLoaded => 'Loaded';

  @override
  String onlineLoadedLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count downloads left today',
      one: '1 download left today',
    );
    return 'Loaded · $_temp0';
  }

  @override
  String get onlineDownloadFailed => 'Couldn\'t download subtitles';

  @override
  String get onlineExactMatch => 'Exact match';

  @override
  String onlineDownloads(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString downloads',
      one: '1 download',
    );
    return '$_temp0';
  }

  @override
  String get onlineHearingImpaired => 'SDH';

  @override
  String get onlineTitleHint => 'Movie or show title';

  @override
  String get onlineSearch => 'Search';

  @override
  String get settingsAccounts => 'Accounts';

  @override
  String get osAccountTitle => 'OpenSubtitles';

  @override
  String get osSignedOutHint =>
      'Sign in to download more subtitles: 20 a day with a free account, 5 without one.';

  @override
  String get osExpired =>
      'Your sign-in expired. Sign in again to keep your download limit.';

  @override
  String get osUsername => 'Username';

  @override
  String get osPassword => 'Password';

  @override
  String get osShowPassword => 'Show password';

  @override
  String get osHidePassword => 'Hide password';

  @override
  String get osSignIn => 'Sign in';

  @override
  String get osSignOut => 'Sign out';

  @override
  String get osNoAccount =>
      'No account yet? Make a free one at opensubtitles.com.';

  @override
  String osSignedInAs(String username) {
    return 'Signed in as $username';
  }

  @override
  String get osVip => 'VIP';

  @override
  String osDownloadsLeft(int remaining, int allowed) {
    final intl.NumberFormat remainingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String remainingString = remainingNumberFormat.format(remaining);
    final intl.NumberFormat allowedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String allowedString = allowedNumberFormat.format(allowed);

    return '$remainingString of $allowedString downloads left today';
  }

  @override
  String get osCheckingDownloads => 'Checking your downloads…';

  @override
  String get osDownloadsFailed => 'Couldn\'t check your downloads.';

  @override
  String get osWrongPassword => 'Wrong username or password.';

  @override
  String get osFillBoth => 'Enter your username and password.';

  @override
  String get osNeedsKeyToSignIn => 'Add an API key above before you sign in.';

  @override
  String get osSignInFailed => 'Couldn\'t sign in. Try again in a moment.';

  @override
  String get osKeychainMissing =>
      'Lume couldn\'t save this on your computer. It needs a keychain, like GNOME Keyring or KWallet.';

  @override
  String get osAdvanced => 'Advanced';

  @override
  String get osOwnKeyTitle => 'Use my own API key';

  @override
  String get osKeyBuiltIn => 'Online search uses the key built into Lume.';

  @override
  String osKeyOwn(String ending) {
    return 'Using your own key ending in $ending.';
  }

  @override
  String get osKeyHint => 'API key';

  @override
  String get osKeyHelp =>
      'You can make a key in your OpenSubtitles profile, under API consumers.';

  @override
  String get osSaveKey => 'Save key';

  @override
  String get osRemoveKey => 'Remove my key';

  @override
  String get osKeyInvalid =>
      'That doesn\'t look like an OpenSubtitles API key.';

  @override
  String get musicAddFolder => 'Add folder';

  @override
  String get musicEmptyTitle => 'Add your music folder';

  @override
  String get musicEmptyBody =>
      'Lume finds your songs, albums and artists and keeps them up to date.';

  @override
  String musicScanning(int scanned, int total) {
    final intl.NumberFormat scannedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String scannedString = scannedNumberFormat.format(scanned);
    final intl.NumberFormat totalNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String totalString = totalNumberFormat.format(total);

    return 'Scanning $scannedString / $totalString';
  }

  @override
  String get musicScanStarting => 'Scanning…';

  @override
  String get musicFolderFailed => 'That folder couldn\'t be added.';

  @override
  String get musicTabSongs => 'Songs';

  @override
  String get musicTabAlbums => 'Albums';

  @override
  String get musicTabArtists => 'Artists';

  @override
  String get musicTabPlaylists => 'Playlists';

  @override
  String get musicSortBy => 'Sort by';

  @override
  String get musicSortTitle => 'Title';

  @override
  String get musicSortArtist => 'Artist';

  @override
  String get musicSortAlbum => 'Album';

  @override
  String get musicSortDateAdded => 'Date added';

  @override
  String get musicSortDuration => 'Duration';

  @override
  String get musicNoSongsYet => 'Looking for songs…';

  @override
  String get musicNothingFound => 'No songs found in your music folders.';

  @override
  String get musicNoPlaylists => 'No playlists yet';

  @override
  String get musicNoPlaylistsBody =>
      'Make one here, or bring one in from an .m3u file.';

  @override
  String get musicNewPlaylist => 'New playlist';

  @override
  String get musicImportM3u => 'Import .m3u';

  @override
  String get musicExportM3u => 'Export .m3u';

  @override
  String get musicPlaylistRename => 'Rename';

  @override
  String get musicPlaylistDelete => 'Delete';

  @override
  String get musicPlaylistNameHint => 'Playlist name';

  @override
  String musicPlaylistCreated(String name) {
    return 'Created $name';
  }

  @override
  String get musicPlaylistRenamed => 'Playlist renamed';

  @override
  String musicPlaylistDeleted(String name) {
    return 'Deleted $name';
  }

  @override
  String musicDeletePlaylistTitle(String name) {
    return 'Delete $name?';
  }

  @override
  String get musicDeletePlaylistBody => 'Its songs stay in your library.';

  @override
  String get musicPlaylistGone => 'This playlist is no longer here.';

  @override
  String get musicPlaylistFailed => 'Couldn\'t change the playlist.';

  @override
  String get musicImportFailed => 'Couldn\'t read that .m3u file.';

  @override
  String get musicExportFailed => 'Couldn\'t write that .m3u file.';

  @override
  String musicImported(String name, int added, int missing) {
    final intl.NumberFormat addedNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String addedString = addedNumberFormat.format(added);
    final intl.NumberFormat missingNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String missingString = missingNumberFormat.format(missing);

    return 'Imported $name · $addedString added · $missingString skipped';
  }

  @override
  String musicExported(String name) {
    return 'Exported $name';
  }

  @override
  String musicAddedToPlaylist(String title, String playlist) {
    return 'Added $title to $playlist';
  }

  @override
  String musicAddedManyToPlaylist(int count, String playlist) {
    return 'Added $count songs to $playlist';
  }

  @override
  String musicPlayPicked(int count) {
    return 'Play $count songs';
  }

  @override
  String get musicRemovedFromPlaylist => 'Removed from the playlist';

  @override
  String get musicPlaylistDrag => 'Drag to reorder';

  @override
  String get musicRemoveFromPlaylist => 'Remove from playlist';

  @override
  String get musicPlaylistMenu => 'Playlist actions';

  @override
  String get musicPlaylistEmpty => 'No songs here yet';

  @override
  String get musicPlaylistEmptyBody =>
      'Find songs below, or right-click a song anywhere and choose “Add to playlist”.';

  @override
  String get musicPlaylistEyebrow => 'Playlist';

  @override
  String get musicFindSongs => 'Find songs to add';

  @override
  String get musicFindSongsHint => 'Search your songs';

  @override
  String musicFindNothing(String query) {
    return 'No songs match “$query”.';
  }

  @override
  String get musicFindAdd => 'Add';

  @override
  String get musicFindAdded => 'Added';

  @override
  String get musicPlay => 'Play';

  @override
  String get musicPause => 'Pause';

  @override
  String get musicShuffle => 'Shuffle';

  @override
  String get musicComingSoon => 'Coming soon';

  @override
  String musicSongCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString songs',
      one: '1 song',
    );
    return '$_temp0';
  }

  @override
  String musicLengthHours(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String musicLengthMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String musicPlayAlbum(String album) {
    return 'Play $album';
  }

  @override
  String musicPlayPlaylist(String name) {
    return 'Play $name';
  }

  @override
  String get musicViewOptions => 'View options';

  @override
  String get musicSortRecentlyAdded => 'Recently added';

  @override
  String get musicSortYear => 'Year';

  @override
  String get musicSortName => 'Name';

  @override
  String get musicSortLabel => 'Sort';

  @override
  String musicAlbumCount(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countString albums',
      one: '1 album',
    );
    return '$_temp0';
  }

  @override
  String get musicAlbumsHeading => 'Albums';

  @override
  String get musicSongsHeading => 'Songs';

  @override
  String musicDisc(int number) {
    return 'Disc $number';
  }

  @override
  String get musicMostPlayed => 'Most played';

  @override
  String get musicAllSongs => 'All songs';

  @override
  String musicKbps(int rate) {
    return '$rate kbps';
  }

  @override
  String musicKhz(String rate) {
    return '$rate kHz';
  }

  @override
  String get musicAlbumGone => 'This album is no longer in your library.';

  @override
  String get musicArtistGone => 'This artist is no longer in your library.';

  @override
  String get musicPlayNext => 'Play next';

  @override
  String get musicAddToQueue => 'Add to queue';

  @override
  String get musicAddToPlaylist => 'Add to playlist';

  @override
  String get musicGoToAlbum => 'Go to album';

  @override
  String get musicGoToArtist => 'Go to artist';

  @override
  String get musicShowInFolder => 'Show in folder';

  @override
  String get musicMore => 'More';

  @override
  String get musicAlbumMore => 'More for this album';

  @override
  String musicNoResults(String query) {
    return 'Nothing matches “$query”';
  }

  @override
  String get musicNoResultsBody => 'Try fewer words, or check the spelling.';

  @override
  String get musicArtistsHeading => 'Artists';

  @override
  String get settingsMusic => 'Music';

  @override
  String get settingsReplayGain => 'Loudness (ReplayGain)';

  @override
  String get settingsReplayGainHint =>
      'Evens out loud and quiet songs that carry ReplayGain tags.';

  @override
  String get settingsReplayGainOff => 'Off';

  @override
  String get settingsReplayGainTrack => 'Per song';

  @override
  String get settingsReplayGainAlbum => 'Per album';

  @override
  String get settingsGapless => 'Gapless playback';

  @override
  String get settingsGaplessHint => 'No silence between songs.';

  @override
  String get settingsPlayback => 'Playback';

  @override
  String get settingsHwdec => 'Hardware decoding';

  @override
  String get settingsHwdecHint =>
      'Picture flickers or scratches? Try Compatible, then Off.';

  @override
  String get settingsHwdecFast => 'Fast';

  @override
  String get settingsHwdecCompatible => 'Compatible';

  @override
  String get settingsHwdecOff => 'Off';

  @override
  String get queueTitle => 'Queue';

  @override
  String get queueOpen => 'Queue';

  @override
  String get queueNowPlaying => 'Playing';

  @override
  String get queueUpNext => 'Up next';

  @override
  String get queueEmpty => 'Nothing in the queue';

  @override
  String get queueEmptyHint =>
      'Play a song, or pick Add to queue in a song\'s menu.';

  @override
  String get queueNothingNext => 'Nothing after this song.';

  @override
  String get queueClear => 'Clear';

  @override
  String get queueCleared => 'Queue cleared';

  @override
  String get queueSaveAsPlaylist => 'Save as playlist';

  @override
  String get toastUndo => 'Undo';

  @override
  String get musicOpenPlaylist => 'Open playlist';

  @override
  String musicRemovedManyFromPlaylist(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $count songs from the playlist',
      one: 'Removed 1 song from the playlist',
    );
    return '$_temp0';
  }

  @override
  String get queueRemove => 'Remove from queue';

  @override
  String get queueShuffleOn => 'Shuffle is on';

  @override
  String get queueShuffleOff => 'Shuffle is off';

  @override
  String get queueRepeatOff => 'Repeat is off';

  @override
  String get queueRepeatAll => 'Repeating the queue';

  @override
  String get queueRepeatOne => 'Repeating this song';

  @override
  String get queueDrag => 'Drag to move';

  @override
  String queueAddedNext(String title) {
    return '$title plays next';
  }

  @override
  String queueAdded(String title) {
    return 'Added $title to the queue';
  }

  @override
  String queueAddedMany(int count) {
    return 'Added $count songs to the queue';
  }

  @override
  String queueAddedNextMany(int count) {
    return '$count songs play next';
  }

  @override
  String get equalizerTitle => 'Equalizer';

  @override
  String get equalizerEnable => 'Enable equalizer';

  @override
  String get equalizerPreset => 'Preset';

  @override
  String get equalizerPreamp => 'Preamp';

  @override
  String get equalizerCustom => 'Custom';

  @override
  String get equalizerSaveFailed => 'Couldn\'t save the equalizer.';

  @override
  String get equalizerReset => 'Reset';

  @override
  String get equalizerDone => 'Done';

  @override
  String equalizerBand(String band) {
    return 'Band $band';
  }

  @override
  String equalizerDecibels(String value) {
    return '$value dB';
  }

  @override
  String get miniBarLabel => 'Music player';

  @override
  String get miniBarPlay => 'Play (Space)';

  @override
  String get miniBarPause => 'Pause (Space)';

  @override
  String miniBarEqualizer(String mod) {
    return 'Equalizer ($mod+E)';
  }

  @override
  String get panelEqualizer => 'Equalizer';

  @override
  String get panelOn => 'On';

  @override
  String miniBarPrevious(String mod) {
    return 'Previous ($mod+←)';
  }

  @override
  String miniBarNext(String mod) {
    return 'Next ($mod+→)';
  }

  @override
  String miniBarLyrics(String mod) {
    return 'Lyrics ($mod+L)';
  }

  @override
  String miniBarShuffleOn(String mod) {
    return 'Shuffle is on ($mod+S)';
  }

  @override
  String miniBarShuffleOff(String mod) {
    return 'Shuffle is off ($mod+S)';
  }

  @override
  String miniBarRepeatOff(String mod) {
    return 'Repeat is off ($mod+R)';
  }

  @override
  String miniBarRepeatAll(String mod) {
    return 'Repeating the queue ($mod+R)';
  }

  @override
  String miniBarRepeatOne(String mod) {
    return 'Repeating this song ($mod+R)';
  }

  @override
  String get miniBarQueue => 'Queue';

  @override
  String get miniBarCloseQueue => 'Close queue';

  @override
  String get miniBarCloseMusic => 'Close';

  @override
  String get miniBarMusicClosed => 'Music closed';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionCreate => 'Create';

  @override
  String get actionSave => 'Save';

  @override
  String get actionClose => 'Close';

  @override
  String get settingsGeneral => 'General';

  @override
  String get settingsOpenWith => 'Open files with Lume';

  @override
  String get settingsOpenWithHint =>
      'In your file manager, right-click a file, choose Open with, then Lume Video Player.';

  @override
  String get settingsSeekStep => 'Seek step';

  @override
  String settingsSeconds(int seconds) {
    return '$seconds s';
  }

  @override
  String get settingsResume => 'Resume where you left off';

  @override
  String get settingsResumeAsk => 'Ask';

  @override
  String get settingsResumeAlways => 'Always';

  @override
  String get settingsResumeNever => 'Never';

  @override
  String get settingsDefaultSpeed => 'Default speed';

  @override
  String get settingsSubtitles => 'Subtitles';

  @override
  String get settingsShowSubtitles => 'Show subtitles';

  @override
  String get settingsShowSubtitlesHint => 'C switches them while you watch.';

  @override
  String get settingsSidecar => 'Load subtitle files next to the video';

  @override
  String get settingsSidecarHint =>
      'Picks up .srt, .ass and .vtt files with the same name as the video.';

  @override
  String get settingsSubtitleLangs => 'Preferred subtitle languages';

  @override
  String get settingsAudioLangs => 'Preferred audio languages';

  @override
  String get settingsLangsHint => 'Lume picks the first one a video has.';

  @override
  String get settingsAddLanguage => 'Add language';

  @override
  String settingsRemoveLanguage(String language) {
    return 'Remove $language';
  }

  @override
  String get settingsSubtitleStyle => 'Subtitle look';

  @override
  String get settingsSubtitleStyleHint =>
      'Also in the subtitle panel (G) while a video plays.';

  @override
  String get settingsResetStyle => 'Reset look';

  @override
  String get settingsAudio => 'Audio';

  @override
  String get settingsOpenEqualizer => 'Open equalizer';

  @override
  String get settingsLibrary => 'Library';

  @override
  String get settingsNoFolders => 'No music folders yet.';

  @override
  String get settingsFolderMissing => 'Folder not found';

  @override
  String settingsRemoveFolder(String folder) {
    return 'Remove $folder';
  }

  @override
  String settingsRemoveFolderTitle(String folder) {
    return 'Remove $folder?';
  }

  @override
  String get settingsRemoveFolderBody =>
      'Its songs leave your library. The files stay where they are.';

  @override
  String get settingsRemove => 'Remove';

  @override
  String get settingsRescan => 'Rescan';

  @override
  String get settingsAbout => 'About';

  @override
  String settingsVersion(String version) {
    return 'Version $version';
  }

  @override
  String get settingsLicenses => 'Licenses';

  @override
  String get settingsViewLicenses => 'View licenses';

  @override
  String get settingsSourceCode => 'Source code';

  @override
  String get settingsOpenLogs => 'Open log folder';

  @override
  String get settingsLogFiles => 'Log files';

  @override
  String get settingsCouldNotOpen => 'Couldn\'t open that.';

  @override
  String get settingsReset => 'Reset to defaults';

  @override
  String get settingsResetTitle => 'Reset every setting?';

  @override
  String get settingsResetBody =>
      'Playback, subtitles, audio, music and the equalizer go back to their defaults. Your library, playlists and OpenSubtitles sign-in stay.';

  @override
  String get settingsResetDone => 'Settings are back to their defaults.';

  @override
  String get settingsResetFailed => 'Couldn\'t reset the settings.';

  @override
  String get nowPlayingTitle => 'Now Playing';

  @override
  String get nowPlayingOpen => 'Open Now Playing';

  @override
  String get nowPlayingHeading => 'Now playing';

  @override
  String get nowPlayingClose => 'Close (Esc)';

  @override
  String get nowPlayingMute => 'Mute';

  @override
  String get nowPlayingUnmute => 'Unmute';

  @override
  String miniBarCloseLyrics(String mod) {
    return 'Close lyrics ($mod+L)';
  }

  @override
  String get nowPlayingLyricsTab => 'Lyrics';

  @override
  String get nowPlayingQueueTab => 'Queue';

  @override
  String get lyricsLoading => 'Looking for lyrics…';

  @override
  String get lyricsNone => 'No lyrics found';

  @override
  String get lyricsNoneHint =>
      'Lume looked in the song\'s tags, for a .lrc file beside it, and on LRCLIB.';

  @override
  String get lyricsOffline =>
      'Check your connection and try again, or add a lyrics file.';

  @override
  String get lyricsRetry => 'Retry';

  @override
  String get lyricsOfflineTitle => 'Couldn\'t reach the lyrics service';

  @override
  String get lyricsAddFile => 'Add lyrics file';

  @override
  String get lyricsFileFilter => 'Lyrics';

  @override
  String get lyricsAddFailed => 'Couldn\'t read that lyrics file';

  @override
  String get nowPlayingMore => 'More for this song';

  @override
  String get lyricsInstrumental => 'Instrumental';

  @override
  String get lyricsInstrumentalHint => 'This song has no words.';

  @override
  String get lyricsFromEmbedded => 'Lyrics from the song\'s tags';

  @override
  String get lyricsFromFile => 'Lyrics from a .lrc file';

  @override
  String get lyricsFromLrclib => 'Lyrics from LRCLIB';

  @override
  String get lyricsLineHint => 'Play from here';

  @override
  String osdNextVideo(String name) {
    return 'Next: $name';
  }

  @override
  String osdPreviousVideo(String name) {
    return 'Previous: $name';
  }

  @override
  String get osdLastInFolder => 'Last video in this folder';

  @override
  String get osdFirstInFolder => 'First video in this folder';

  @override
  String get screenshotSaved => 'Screenshot saved';

  @override
  String get screenshotShowInFolder => 'Show in folder';

  @override
  String get screenshotFailed => 'Couldn\'t save the screenshot';

  @override
  String get videoMenuSubtitles => 'Subtitles';

  @override
  String get videoMenuAudio => 'Audio';

  @override
  String get videoMenuSpeed => 'Speed';

  @override
  String get videoMenuScreenshot => 'Screenshot';

  @override
  String get videoMenuOff => 'Off';

  @override
  String get videoMenuNone => 'None in this video';

  @override
  String videoMenuSpeedValue(String speed) {
    return '$speed×';
  }

  @override
  String get videoMenuFullscreen => 'Fullscreen';

  @override
  String get videoMenuExitFullscreen => 'Exit fullscreen';

  @override
  String get videoMenuMiniPlayer => 'Mini-player';

  @override
  String get videoMenuAlwaysOnTop => 'Always on top';

  @override
  String get videoMenuSyncToAudio => 'Sync subtitles to audio';

  @override
  String get videoMenuShowInFolder => 'Show in folder';

  @override
  String get playerPreviousVideo => 'Previous video (Shift+N)';

  @override
  String get playerNextVideo => 'Next video (N)';

  @override
  String get endReplay => 'Replay';

  @override
  String get endNextEpisode => 'Next episode';

  @override
  String get endNextVideo => 'Next video';

  @override
  String endUpNext(int seconds) {
    return 'Starts in $seconds s';
  }

  @override
  String get endUpNextLabel => 'Up next';

  @override
  String get endFinished => 'Finished';

  @override
  String get endCancel => 'Cancel';

  @override
  String get osdOneAudioTrack => 'Only one audio track';

  @override
  String get osdNoAudioTrack => 'No audio track';

  @override
  String get settingsAppearance => 'Appearance';

  @override
  String get settingsAudioMusic => 'Audio & music';

  @override
  String get settingsAppearanceAbout => 'Appearance & about';

  @override
  String get settingsResetAll => 'Reset all settings';

  @override
  String get settingsResetShort => 'Reset';

  @override
  String get settingsResetAllHint =>
      'Your library, playlists and OpenSubtitles sign-in stay.';

  @override
  String get settingsOutput => 'Output device';

  @override
  String get settingsOutputHint =>
      'System default follows the device your computer uses.';

  @override
  String get settingsOutputDefault => 'System default';

  @override
  String settingsOutputGone(String name) {
    return '$name (not connected)';
  }

  @override
  String settingsLibrarySummary(int songs, int albums) {
    final intl.NumberFormat songsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String songsString = songsNumberFormat.format(songs);
    final intl.NumberFormat albumsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String albumsString = albumsNumberFormat.format(albums);

    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songsString songs',
      one: '1 song',
    );
    String _temp1 = intl.Intl.pluralLogic(
      albums,
      locale: localeName,
      other: '$albumsString albums',
      one: '1 album',
    );
    return '$_temp0 in $_temp1';
  }

  @override
  String settingsLastScan(String when) {
    return 'Last scanned $when';
  }

  @override
  String get settingsNeverScanned => 'Not scanned yet';

  @override
  String get settingsSubtitleLook => 'Look';

  @override
  String get settingsSubtitlePreview => 'This is how subtitles will look';

  @override
  String get settingsShortcuts => 'Keyboard shortcuts';

  @override
  String get settingsShortcutsShow => 'Show';

  @override
  String get settingsUpdates => 'Updates';

  @override
  String get settingsUpdatesHint => 'New versions are on the releases page.';

  @override
  String get settingsCheckUpdates => 'Check for updates';

  @override
  String get osKeyMissingNote =>
      'Online subtitles need an API key. Add one below to search and download.';

  @override
  String get shortcutsTitle => 'Keyboard shortcuts';

  @override
  String get shortcutsGlobal => 'Anywhere';

  @override
  String get shortcutsVideo => 'Video player';

  @override
  String get shortcutsMusic => 'Music';

  @override
  String get shortcutOpen => 'Open a file';

  @override
  String get shortcutSearch => 'Search everything';

  @override
  String get shortcutPages => 'Home, Songs, Albums, Artists';

  @override
  String get shortcutSettings => 'Settings';

  @override
  String get shortcutQueue => 'Queue';

  @override
  String get shortcutSidebar => 'Show or hide the sidebar';

  @override
  String get shortcutBackForward => 'Back, forward';

  @override
  String get shortcutQuit => 'Quit';

  @override
  String get shortcutPlayPause => 'Play or pause';

  @override
  String get shortcutSeek => 'Back or ahead one seek step';

  @override
  String get shortcutSeekLong => 'Back or ahead 60 seconds';

  @override
  String get shortcutJump => 'Jump to 0% to 90%';

  @override
  String get shortcutFrame => 'One frame back or ahead (paused)';

  @override
  String get shortcutVolume => 'Volume up or down';

  @override
  String get shortcutMute => 'Mute';

  @override
  String get shortcutFullscreen => 'Full screen';

  @override
  String get shortcutSubtitles => 'Subtitles on or off';

  @override
  String get shortcutSubtitleTrack => 'Next subtitle track';

  @override
  String get shortcutAudioTrack => 'Next audio track';

  @override
  String get shortcutSubtitleOffset => 'Subtitles 0.1 s earlier or later';

  @override
  String get shortcutSpeed => 'Slower, faster, normal speed';

  @override
  String get shortcutScreenshot => 'Screenshot';

  @override
  String get shortcutMiniPlayer => 'Mini player';

  @override
  String get shortcutNextFile => 'Next or previous video';

  @override
  String get shortcutPanel => 'Settings panel';

  @override
  String get shortcutTrack => 'Next or previous song';

  @override
  String get shortcutShuffle => 'Shuffle';

  @override
  String get shortcutRepeat => 'Repeat';

  @override
  String get shortcutLyrics => 'Lyrics';

  @override
  String get shortcutEqualizer => 'Equalizer';

  @override
  String get shortcutPickAll => 'Pick every song in the list';

  @override
  String get settingsTheme => 'Theme';

  @override
  String get settingsThemeHint => 'Videos always play on a dark screen.';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get navWatch => 'Watch';

  @override
  String get navListen => 'Listen';

  @override
  String get paletteButton => 'Search';

  @override
  String get paletteHint => 'Search videos, music, pages and actions';

  @override
  String get paletteRecentSearches => 'Recent searches';

  @override
  String get palettePages => 'Pages';

  @override
  String get paletteActions => 'Actions';

  @override
  String get paletteVideos => 'Videos';

  @override
  String get paletteFolders => 'Folders';

  @override
  String get paletteOpenFile => 'Open file';

  @override
  String get paletteAddMusicFolder => 'Add music folder';

  @override
  String get paletteToggleSidebar => 'Show or hide the sidebar';

  @override
  String get paletteThemeDark => 'Theme: Dark';

  @override
  String get paletteThemeLight => 'Theme: Light';

  @override
  String get paletteThemeSystem => 'Theme: Follow system';

  @override
  String get paletteShuffleOn => 'Turn shuffle on';

  @override
  String get paletteShuffleOff => 'Turn shuffle off';

  @override
  String get paletteRepeatAll => 'Repeat all songs';

  @override
  String get paletteRepeatOne => 'Repeat this song';

  @override
  String get paletteRepeatOff => 'Turn repeat off';

  @override
  String paletteSleepIn(int minutes) {
    return 'Sleep timer: $minutes min';
  }

  @override
  String get paletteSleepEndOfFile => 'Sleep timer: end of this video or song';

  @override
  String get paletteSleepOff => 'Turn off sleep timer';

  @override
  String paletteSettingWhere(String page) {
    return 'Settings · $page';
  }

  @override
  String get settingsLibraryFolders => 'Library folders';

  @override
  String get paletteMove => 'to move';

  @override
  String get paletteChoose => 'to choose';

  @override
  String get paletteClose => 'to close';

  @override
  String paletteButtonTooltip(String shortcut) {
    return 'Search Lume ($shortcut)';
  }

  @override
  String get navBack => 'Back';

  @override
  String get navForward => 'Forward';

  @override
  String get sidebarCollapse => 'Collapse sidebar';

  @override
  String get sidebarExpand => 'Expand sidebar';

  @override
  String get sidebarNewPlaylist => 'New playlist';

  @override
  String get rightPanelClose => 'Close panel';

  @override
  String get rightPanelResize => 'Drag to resize the panel';

  @override
  String get songsResizeColumn => 'Drag to resize the column';

  @override
  String get songsComfortable => 'Comfortable rows';

  @override
  String get songsCompact => 'Compact rows';

  @override
  String get sidebarResize => 'Drag to resize the sidebar';

  @override
  String videoResumeFrom(String time) {
    return 'Resume from $time';
  }

  @override
  String get videoPlay => 'Play';

  @override
  String get videoPlayFromStart => 'Play from the start';

  @override
  String get videoMarkWatched => 'Mark as watched';

  @override
  String get videoMarkUnwatched => 'Mark as unwatched';

  @override
  String get videoRemoveContinue => 'Remove from Continue watching';

  @override
  String get videoLocate => 'Locate file…';

  @override
  String videoLocateWrong(String title) {
    return 'That file isn’t $title. Pick the moved copy of the same video.';
  }

  @override
  String get videoDetails => 'File details';

  @override
  String get videoDetailsLocation => 'Location';

  @override
  String get videoDetailsSize => 'Size';

  @override
  String get videoDetailsLength => 'Length';

  @override
  String get videoDetailsProgress => 'Progress';

  @override
  String get videoDetailsLastWatched => 'Last watched';

  @override
  String get videoDetailsUnknown => 'Unknown';

  @override
  String get videoDetailsClose => 'Close';

  @override
  String videoSizeMegabytes(String size) {
    return '$size MB';
  }

  @override
  String videoSizeGigabytes(String size) {
    return '$size GB';
  }

  @override
  String get settingsMusicFolders => 'Music';

  @override
  String get settingsVideoFolders => 'Videos';

  @override
  String get settingsNoVideoFolders =>
      'No video folders yet. Add one and Lume sorts it into movies, shows and other videos.';

  @override
  String get settingsRemoveVideoFolderBody =>
      'Its videos leave your library. The files and what you watched stay.';

  @override
  String settingsVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '1 video',
    );
    return '$_temp0';
  }

  @override
  String get settingsVideoScanning => 'Scanning…';

  @override
  String get navMovies => 'Movies';

  @override
  String get navOtherVideos => 'Other videos';

  @override
  String libraryFilmCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count films',
      one: '1 film',
    );
    return '$_temp0';
  }

  @override
  String libraryVideoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos',
      one: '1 video',
    );
    return '$_temp0';
  }

  @override
  String libraryInFolder(String things, String folder) {
    return '$things in $folder';
  }

  @override
  String libraryInProgressCount(int count) {
    return '$count in progress';
  }

  @override
  String get libraryNotWatched => 'Not watched';

  @override
  String get libraryWatched => 'Watched';

  @override
  String get librarySort => 'Sort';

  @override
  String get librarySortRecentlyWatched => 'Recently watched';

  @override
  String get librarySortTitle => 'Title';

  @override
  String get librarySortYear => 'Year';

  @override
  String get librarySortRecentlyAdded => 'Recently added';

  @override
  String get libraryNoFolders => 'No video folders yet';

  @override
  String get libraryNoFoldersBody =>
      'Add a folder of films and shows, and Lume sorts it into movies, shows and other videos.';

  @override
  String get libraryAddFolder => 'Add a video folder';

  @override
  String get libraryNoMovies => 'No films in your video folders';

  @override
  String get libraryNoMoviesBody =>
      'A film needs its year in the file name, like Arrival (2016).mkv.';

  @override
  String get libraryNoOther => 'No other videos';

  @override
  String get libraryNoOtherBody =>
      'Clips without a year or an episode number show here.';

  @override
  String get libraryNoMatch => 'Nothing here with this filter.';

  @override
  String get watchTitle => 'Watch';

  @override
  String get watchNextEpisode => 'Next episode';

  @override
  String get watchAddedLately => 'Added lately';

  @override
  String get watchNewEpisode => 'New episode';

  @override
  String get watchNextSeason => 'Next season';

  @override
  String get watchCaughtUp =>
      'You’re all caught up. New videos in your folders show up here.';

  @override
  String get navShows => 'Shows';

  @override
  String libraryShowCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shows',
      one: '1 show',
    );
    return '$_temp0';
  }

  @override
  String librarySeasonCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seasons',
      one: '1 season',
    );
    return '$_temp0';
  }

  @override
  String libraryEpisodeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0';
  }

  @override
  String libraryWatchedOf(int watched, int total) {
    return '$watched of $total watched';
  }

  @override
  String get libraryAllWatched => 'All watched';

  @override
  String get libraryNoShows => 'No shows in your video folders';

  @override
  String get libraryNoShowsBody =>
      'An episode needs its season and number in the file name, like Harbor Lights S01E04.mkv.';

  @override
  String showNextChip(String episode) {
    return 'Next: $episode';
  }

  @override
  String get showGone => 'This show is no longer in your video folders';

  @override
  String showSeason(int season) {
    return 'Season $season';
  }

  @override
  String get showLabel => 'Show';

  @override
  String showResume(String episode) {
    return 'Resume $episode';
  }

  @override
  String showPlay(String episode) {
    return 'Play $episode';
  }

  @override
  String get showUpNext => 'Up next';

  @override
  String showEpisode(int number) {
    return 'Episode $number';
  }
}
