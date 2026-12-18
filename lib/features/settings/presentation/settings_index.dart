import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';

/// One setting the command palette can find (UX-13): its row label, the
/// page it sits on, and its hint as extra words to match.
typedef SettingEntry = ({String label, SettingsPage page, String? hint});

/// Every setting row by the words on screen, page by page, so a search
/// for "subtitle size" or "flicker" lands on the right page.
List<SettingEntry> settingsIndex(AppLocalizations l10n) => [
  (
    label: l10n.settingsHwdec,
    page: SettingsPage.playback,
    hint: l10n.settingsHwdecHint,
  ),
  (label: l10n.settingsSeekStep, page: SettingsPage.playback, hint: null),
  (label: l10n.settingsResume, page: SettingsPage.playback, hint: null),
  (label: l10n.settingsDefaultSpeed, page: SettingsPage.playback, hint: null),
  (
    label: l10n.settingsOpenWith,
    page: SettingsPage.playback,
    hint: l10n.settingsOpenWithHint,
  ),
  (
    label: l10n.settingsShowSubtitles,
    page: SettingsPage.subtitles,
    hint: l10n.settingsShowSubtitlesHint,
  ),
  (
    label: l10n.settingsSidecar,
    page: SettingsPage.subtitles,
    hint: l10n.settingsSidecarHint,
  ),
  (
    label: l10n.settingsSubtitleLangs,
    page: SettingsPage.subtitles,
    hint: l10n.settingsLangsHint,
  ),
  (label: l10n.panelSubtitleSize, page: SettingsPage.subtitles, hint: null),
  (label: l10n.panelSubtitleOutline, page: SettingsPage.subtitles, hint: null),
  (label: l10n.panelSubtitlePosition, page: SettingsPage.subtitles, hint: null),
  (label: l10n.panelSubtitleColor, page: SettingsPage.subtitles, hint: null),
  (
    label: l10n.panelSubtitleBackground,
    page: SettingsPage.subtitles,
    hint: null,
  ),
  (label: l10n.panelSubtitleOpacity, page: SettingsPage.subtitles, hint: null),
  (
    label: l10n.panelAssOverride,
    page: SettingsPage.subtitles,
    hint: l10n.panelAssOverrideHint,
  ),
  (
    label: l10n.settingsOutput,
    page: SettingsPage.audio,
    hint: l10n.settingsOutputHint,
  ),
  (
    label: l10n.settingsAudioLangs,
    page: SettingsPage.audio,
    hint: l10n.settingsLangsHint,
  ),
  (label: l10n.equalizerTitle, page: SettingsPage.audio, hint: null),
  (
    label: l10n.settingsReplayGain,
    page: SettingsPage.audio,
    hint: l10n.settingsReplayGainHint,
  ),
  (
    label: l10n.settingsGapless,
    page: SettingsPage.audio,
    hint: l10n.settingsGaplessHint,
  ),
  (
    label: l10n.settingsLibraryFolders,
    page: SettingsPage.library,
    hint: l10n.settingsRescan,
  ),
  (label: l10n.osOwnKeyTitle, page: SettingsPage.accounts, hint: null),
  (
    label: l10n.osAccountTitle,
    page: SettingsPage.accounts,
    hint: l10n.osSignIn,
  ),
  (
    label: l10n.settingsTheme,
    page: SettingsPage.appearance,
    hint: l10n.settingsThemeHint,
  ),
  (
    label: l10n.settingsUpdates,
    page: SettingsPage.appearance,
    hint: l10n.settingsUpdatesHint,
  ),
  (label: l10n.settingsShortcuts, page: SettingsPage.appearance, hint: null),
  (label: l10n.settingsLicenses, page: SettingsPage.appearance, hint: null),
  (label: l10n.settingsLogFiles, page: SettingsPage.appearance, hint: null),
  (
    label: l10n.settingsResetAll,
    page: SettingsPage.appearance,
    hint: l10n.settingsResetAllHint,
  ),
];
