import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/link_opener.dart';
import 'package:lume/core/result.dart';
import 'package:lume/features/equalizer/application/eq_controller.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Settings changes that mpv has to hear about at once, and the About
/// actions (P8-02). Widgets call these so they need no services.
class SettingsActions {
  SettingsActions(this._ref);

  final Ref _ref;

  AppSettingsController get _settings =>
      _ref.read(appSettingsControllerProvider.notifier);
  PlayerService get _player => _ref.read(playerServiceProvider);

  /// Subtitle languages mpv picks first, in order.
  Future<void> setSubtitleLanguages(List<String> codes) async {
    await _settings.setSubsPreferredLangs(codes);
    await _applyLanguages();
  }

  /// Audio languages mpv picks first, in order.
  Future<void> setAudioLanguages(List<String> codes) async {
    await _settings.setAudioPreferredLangs(codes);
    await _applyLanguages();
  }

  /// Whether subtitles show; the video playing follows at once.
  Future<void> setShowSubtitles({required bool enabled}) async {
    await _settings.setSubsEnabled(enabled: enabled);
    _ref
        .read(playerControllerProvider.notifier)
        .setSubtitlesVisible(visible: enabled);
  }

  /// Whether subtitle files next to a video load with it.
  Future<void> setSidecarSubtitles({required bool enabled}) async {
    await _settings.setSubsAutoLoadSidecar(enabled: enabled);
    await _player.setSidecarSubtitles(enabled: enabled);
  }

  /// Sends sound to [name] (`audio.device`); what plays moves at once.
  Future<void> setAudioDevice(String name) async {
    await _settings.setAudioDevice(name);
    await _player.setAudioDevice(name);
  }

  /// Opens Lume's releases page, where new versions are (UX-11).
  Future<bool> openReleases() =>
      _ref.read(linkOpenerProvider).open(lumeReleasesUrl);

  /// Every setting back to its default (docs/03), the OpenSubtitles
  /// account aside, and mpv follows.
  Future<Result<void, LumeError>> resetToDefaults() async {
    final result = await _settings.resetToDefaults();
    if (result.isFailure) return result;
    const defaults = AppSettings();
    await _player.setHardwareDecoding(defaults.hwdec);
    await _player.setAudioDevice(defaults.audioDevice);
    await _player.setSidecarSubtitles(enabled: defaults.subsAutoLoadSidecar);
    await _applyLanguages();
    await _ref.read(eqControllerProvider.notifier).restore();
    _ref
        .read(playerControllerProvider.notifier)
        .setSubtitlesVisible(visible: defaults.subsEnabled);
    return result;
  }

  /// Opens the folder that holds Lume's log.
  Future<bool> openLogFolder() async {
    final dir = await _ref.read(logFolderProvider.future);
    return _ref.read(fileManagerProvider).reveal(p.join(dir, 'lume.log'));
  }

  /// Opens Lume's page on GitHub.
  Future<bool> openSourceCode() =>
      _ref.read(linkOpenerProvider).open(lumeSourceUrl);

  Future<void> _applyLanguages() async {
    final settings = await _ref.read(appSettingsControllerProvider.future);
    await _player.setPreferredLanguages(
      subtitles: settings.subsPreferredLangs,
      audio: settings.audioPreferredLangs,
    );
  }
}

/// Where the log lives: `<appSupport>/logs` (see `LoggingService`).
Future<String> logDirectory() async =>
    p.join((await getApplicationSupportDirectory()).path, 'logs');

/// [logDirectory], overridden in tests.
final logFolderProvider = FutureProvider<String>((ref) => logDirectory());

final settingsActionsProvider = Provider<SettingsActions>(SettingsActions.new);

/// The outputs mpv can play to, read when Settings → Audio & music opens.
final audioDevicesProvider = FutureProvider.autoDispose<List<AudioDevice>>(
  (ref) => ref.read(playerServiceProvider).audioDevices(),
);

/// Whether [path] is a folder that exists (the Library list marks the
/// ones that are gone, such as an unplugged drive).
bool folderExists(String path) => Directory(path).existsSync();
