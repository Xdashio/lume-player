import 'dart:convert';

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/db/database.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_service.freezed.dart';
part 'settings_service.g.dart';

/// All persisted setting keys in `docs/03-DATA-MODEL.md`.
abstract final class SettingKeys {
  static const playerDefaultSpeed = 'player.defaultSpeed';
  static const playerHwdec = 'player.hwdec';
  static const playerVolume = 'player.volume';
  static const playerVolumeMax = 'player.volumeMax';
  static const playerSeekStepS = 'player.seekStepS';
  static const playerResume = 'player.resume';

  static const subsEnabled = 'subs.enabled';
  static const subsPreferredLangs = 'subs.preferredLangs';
  static const subsStyle = 'subs.style';
  static const subsAutoLoadSidecar = 'subs.autoLoadSidecar';

  static const audioPreferredLangs = 'audio.preferredLangs';
  static const audioDevice = 'audio.device';

  static const musicGapless = 'music.gapless';
  static const musicReplayGain = 'music.replaygain';

  static const eqEnabled = 'eq.enabled';
  static const eqPreset = 'eq.preset';
  static const eqBands = 'eq.bands';
  static const eqPreamp = 'eq.preamp';

  static const uiThemeMode = 'ui.themeMode';
  static const uiMiniPlayerBounds = 'ui.miniPlayerBounds';
  static const uiSidebarWidth = 'ui.sidebarWidth';
  static const uiSidebarCollapsed = 'ui.sidebarCollapsed';
  static const uiRightPanelWidth = 'ui.rightPanelWidth';
  static const uiSongsTable = 'ui.songsTable';
  static const uiRecentSearches = 'ui.recentSearches';
  static const openSubtitlesUsername = 'opensubtitles.username';

  /// What Settings → Reset to defaults clears: every key but the
  /// OpenSubtitles account, which has its own Sign out.
  static const resettable = [
    playerDefaultSpeed,
    playerHwdec,
    playerVolume,
    playerVolumeMax,
    playerSeekStepS,
    playerResume,
    subsEnabled,
    subsPreferredLangs,
    subsStyle,
    subsAutoLoadSidecar,
    audioPreferredLangs,
    audioDevice,
    musicGapless,
    musicReplayGain,
    eqEnabled,
    eqPreset,
    eqBands,
    eqPreamp,
    uiMiniPlayerBounds,
  ];
}

/// Subtitle rendering defaults and user overrides (`subs.style`, P3-04).
///
/// The style Lume draws text subtitles with: [size] 23–92 (46 is the
/// standard size, shown as 100%), [color] `#RRGGBB`, outline [border] 0–5,
/// the box behind the text ([box] on/off, [bg] `#AARRGGBB` whose alpha is
/// its opacity) and [pos] 50–100 (95 is the usual place near the bottom).
/// With [assOverride] off, styled ASS/SSA tracks keep their own look and
/// mpv draws them.
@freezed
abstract class SubtitleStyleSetting with _$SubtitleStyleSetting {
  const factory SubtitleStyleSetting({
    @Default(46) int size,
    @Default('#FFFFFF') String color,
    @Default(0.0) double border,
    @Default(true) bool box,
    @Default('#B3000000') String bg,
    @Default(95) int pos,
    @Default(false) bool assOverride,
  }) = _SubtitleStyleSetting;

  const SubtitleStyleSetting._();

  factory SubtitleStyleSetting.fromJson(Map<String, dynamic> json) {
    const d = SubtitleStyleSetting();
    return SubtitleStyleSetting(
      size: (json['size'] as num?)?.toInt() ?? d.size,
      color: json['color'] as String? ?? d.color,
      border: (json['border'] as num?)?.toDouble() ?? d.border,
      box: json['box'] as bool? ?? d.box,
      bg: json['bg'] as String? ?? d.bg,
      pos: (json['pos'] as num?)?.toInt() ?? d.pos,
      assOverride: json['assOverride'] as bool? ?? d.assOverride,
    );
  }

  Map<String, dynamic> toJson() => {
    'size': size,
    'color': color,
    'border': border,
    'box': box,
    'bg': bg,
    'pos': pos,
    'assOverride': assOverride,
  };
}

/// Persisted mini-player window bounds (`ui.miniPlayerBounds`).
@freezed
abstract class MiniPlayerBounds with _$MiniPlayerBounds {
  const factory MiniPlayerBounds({
    required double x,
    required double y,
    required double width,
    required double height,
  }) = _MiniPlayerBounds;

  const MiniPlayerBounds._();

  factory MiniPlayerBounds.fromJson(Map<String, dynamic> json) {
    return MiniPlayerBounds(
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      width: (json['width'] as num).toDouble(),
      height: (json['height'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'x': x,
    'y': y,
    'width': width,
    'height': height,
  };
}

/// Immutable snapshot of all 20 settings with defaults from `docs/03`.
@freezed
abstract class AppSettings with _$AppSettings {
  const factory AppSettings({
    @Default(1.0) double defaultSpeed,
    @Default('auto-safe') String hwdec,
    @Default(100) int volume,
    @Default(600) int volumeMax,
    @Default(10) int seekStepS,
    @Default('ask') String resume,
    @Default(true) bool subsEnabled,
    @Default(['en']) List<String> subsPreferredLangs,
    @Default(SubtitleStyleSetting()) SubtitleStyleSetting subsStyle,
    @Default(true) bool subsAutoLoadSidecar,
    @Default(['en']) List<String> audioPreferredLangs,
    @Default('auto') String audioDevice,
    @Default(true) bool musicGapless,
    @Default('album') String musicReplayGain,
    @Default(false) bool eqEnabled,
    @Default('Flat') String eqPreset,
    @Default([0, 0, 0, 0, 0, 0, 0, 0, 0, 0]) List<double> eqBands,
    @Default(0.0) double eqPreamp,
    @Default('system') String themeMode,
    @Default(232.0) double sidebarWidth,
    @Default(false) bool sidebarCollapsed,
    @Default(340.0) double rightPanelWidth,
    MiniPlayerBounds? miniPlayerBounds,
    String? openSubtitlesUsername,
  }) = _AppSettings;
}

/// Overridden in `main.dart` (or tests) with the opened [AppDatabase].
@Riverpod(keepAlive: true)
AppDatabase appDatabase(Ref ref) {
  throw UnimplementedError(
    'appDatabaseProvider must be overridden with an opened AppDatabase.',
  );
}

@Riverpod(keepAlive: true)
SettingsService settingsService(Ref ref) {
  return SettingsService(ref.watch(appDatabaseProvider));
}

/// Reactive Riverpod controller over persisted [AppSettings].
@Riverpod(keepAlive: true)
class AppSettingsController extends _$AppSettingsController {
  @override
  Future<AppSettings> build() async {
    final service = ref.watch(settingsServiceProvider);
    final result = await service.loadAll();
    return switch (result) {
      Success(:final value) => value,
      Failure(:final error) => throw StateError(error.message),
    };
  }

  Future<Result<void, LumeError>> setDefaultSpeed(double value) =>
      _update(() => ref.read(settingsServiceProvider).setDefaultSpeed(value));

  Future<Result<void, LumeError>> setHwdec(String value) =>
      _update(() => ref.read(settingsServiceProvider).setHwdec(value));

  Future<Result<void, LumeError>> setAudioDevice(String value) =>
      _update(() => ref.read(settingsServiceProvider).setAudioDevice(value));

  Future<Result<void, LumeError>> setVolume(int value) =>
      _update(() => ref.read(settingsServiceProvider).setVolume(value));

  Future<Result<void, LumeError>> setVolumeMax(int value) =>
      _update(() => ref.read(settingsServiceProvider).setVolumeMax(value));

  Future<Result<void, LumeError>> setSeekStepS(int value) =>
      _update(() => ref.read(settingsServiceProvider).setSeekStepS(value));

  Future<Result<void, LumeError>> setResume(String value) =>
      _update(() => ref.read(settingsServiceProvider).setResume(value));

  Future<Result<void, LumeError>> setSubsEnabled({required bool enabled}) =>
      _update(() => ref.read(settingsServiceProvider).setSubsEnabled(enabled));

  Future<Result<void, LumeError>> setSubsPreferredLangs(List<String> value) =>
      _update(
        () => ref.read(settingsServiceProvider).setSubsPreferredLangs(value),
      );

  Future<Result<void, LumeError>> setSubsStyle(SubtitleStyleSetting value) =>
      _update(() => ref.read(settingsServiceProvider).setSubsStyle(value));

  Future<Result<void, LumeError>> setSubsAutoLoadSidecar({
    required bool enabled,
  }) => _update(
    () => ref.read(settingsServiceProvider).setSubsAutoLoadSidecar(enabled),
  );

  Future<Result<void, LumeError>> setAudioPreferredLangs(List<String> value) =>
      _update(
        () => ref.read(settingsServiceProvider).setAudioPreferredLangs(value),
      );

  Future<Result<void, LumeError>> setMusicGapless({required bool enabled}) =>
      _update(() => ref.read(settingsServiceProvider).setMusicGapless(enabled));

  Future<Result<void, LumeError>> setMusicReplayGain(String value) => _update(
    () => ref.read(settingsServiceProvider).setMusicReplayGain(value),
  );

  Future<Result<void, LumeError>> setThemeMode(String value) =>
      _update(() => ref.read(settingsServiceProvider).setThemeMode(value));

  Future<Result<void, LumeError>> setEqEnabled({required bool enabled}) =>
      _update(() => ref.read(settingsServiceProvider).setEqEnabled(enabled));

  Future<Result<void, LumeError>> setEqPreset(String value) =>
      _update(() => ref.read(settingsServiceProvider).setEqPreset(value));

  Future<Result<void, LumeError>> setEqBands(List<double> value) =>
      _update(() => ref.read(settingsServiceProvider).setEqBands(value));

  Future<Result<void, LumeError>> setEqPreamp(double value) =>
      _update(() => ref.read(settingsServiceProvider).setEqPreamp(value));

  Future<Result<void, LumeError>> setSidebarWidth(double value) =>
      _update(() => ref.read(settingsServiceProvider).setSidebarWidth(value));

  Future<Result<void, LumeError>> setRightPanelWidth(double value) => _update(
    () => ref.read(settingsServiceProvider).setRightPanelWidth(value),
  );

  Future<Result<void, LumeError>> setSidebarCollapsed({
    required bool collapsed,
  }) => _update(
    () => ref.read(settingsServiceProvider).setSidebarCollapsed(collapsed),
  );

  Future<Result<void, LumeError>> setMiniPlayerBounds(
    MiniPlayerBounds? value,
  ) => _update(
    () => ref.read(settingsServiceProvider).setMiniPlayerBounds(value),
  );

  Future<Result<void, LumeError>> setOpenSubtitlesUsername(String? value) =>
      _update(
        () => ref.read(settingsServiceProvider).setOpenSubtitlesUsername(value),
      );

  /// Settings → Reset to defaults (all but the OpenSubtitles account).
  Future<Result<void, LumeError>> resetToDefaults() =>
      _update(() => ref.read(settingsServiceProvider).resetToDefaults());

  Future<Result<void, LumeError>> _update(
    Future<Result<void, LumeError>> Function() write,
  ) async {
    final writeResult = await write();
    if (writeResult.isFailure) return writeResult;

    final reloaded = await ref.read(settingsServiceProvider).loadAll();
    if (reloaded case Success(:final value)) {
      state = AsyncData(value);
      return const Result.success(null);
    }
    return Result.failure(reloaded.errorOrNull!);
  }
}

/// Typed persistence service backed by Drift `settings` table (`docs/03`).
class SettingsService {
  SettingsService(this._db);

  final AppDatabase _db;

  static const _defaults = AppSettings();

  // --- Typed getters ---

  Future<Result<double, LumeError>> getDefaultSpeed() =>
      _readDouble(SettingKeys.playerDefaultSpeed, _defaults.defaultSpeed);

  Future<Result<String, LumeError>> getHwdec() =>
      _readString(SettingKeys.playerHwdec, _defaults.hwdec);

  Future<Result<String, LumeError>> getAudioDevice() =>
      _readString(SettingKeys.audioDevice, _defaults.audioDevice);

  Future<Result<int, LumeError>> getVolume() =>
      _readInt(SettingKeys.playerVolume, _defaults.volume);

  Future<Result<int, LumeError>> getVolumeMax() =>
      _readInt(SettingKeys.playerVolumeMax, _defaults.volumeMax);

  Future<Result<int, LumeError>> getSeekStepS() =>
      _readInt(SettingKeys.playerSeekStepS, _defaults.seekStepS);

  Future<Result<String, LumeError>> getResume() =>
      _readString(SettingKeys.playerResume, _defaults.resume);

  Future<Result<bool, LumeError>> getSubsEnabled() =>
      _readBool(SettingKeys.subsEnabled, _defaults.subsEnabled);

  Future<Result<List<String>, LumeError>> getSubsPreferredLangs() =>
      _readStringList(
        SettingKeys.subsPreferredLangs,
        _defaults.subsPreferredLangs,
      );

  Future<Result<SubtitleStyleSetting, LumeError>> getSubsStyle() => _readMapped(
    SettingKeys.subsStyle,
    _defaults.subsStyle,
    (raw) => SubtitleStyleSetting.fromJson(
      Map<String, dynamic>.from(raw! as Map<dynamic, dynamic>),
    ),
  );

  Future<Result<bool, LumeError>> getSubsAutoLoadSidecar() =>
      _readBool(SettingKeys.subsAutoLoadSidecar, _defaults.subsAutoLoadSidecar);

  Future<Result<List<String>, LumeError>> getAudioPreferredLangs() =>
      _readStringList(
        SettingKeys.audioPreferredLangs,
        _defaults.audioPreferredLangs,
      );

  Future<Result<bool, LumeError>> getMusicGapless() =>
      _readBool(SettingKeys.musicGapless, _defaults.musicGapless);

  Future<Result<String, LumeError>> getMusicReplayGain() =>
      _readString(SettingKeys.musicReplayGain, _defaults.musicReplayGain);

  Future<Result<String, LumeError>> getThemeMode() =>
      _readString(SettingKeys.uiThemeMode, _defaults.themeMode);

  Future<Result<bool, LumeError>> getEqEnabled() =>
      _readBool(SettingKeys.eqEnabled, _defaults.eqEnabled);

  Future<Result<String, LumeError>> getEqPreset() =>
      _readString(SettingKeys.eqPreset, _defaults.eqPreset);

  Future<Result<List<double>, LumeError>> getEqBands() =>
      _readDoubleList(SettingKeys.eqBands, _defaults.eqBands);

  Future<Result<double, LumeError>> getEqPreamp() =>
      _readDouble(SettingKeys.eqPreamp, _defaults.eqPreamp);

  Future<Result<MiniPlayerBounds?, LumeError>> getMiniPlayerBounds() =>
      _readMapped<MiniPlayerBounds?>(
        SettingKeys.uiMiniPlayerBounds,
        null,
        (raw) => raw == null
            ? null
            : MiniPlayerBounds.fromJson(
                Map<String, dynamic>.from(raw as Map<dynamic, dynamic>),
              ),
      );

  Future<Result<String?, LumeError>> getOpenSubtitlesUsername() =>
      _readNullableString(SettingKeys.openSubtitlesUsername);

  // --- Typed setters ---

  Future<Result<void, LumeError>> setDefaultSpeed(double value) =>
      _write(SettingKeys.playerDefaultSpeed, value);

  Future<Result<void, LumeError>> setHwdec(String value) =>
      _write(SettingKeys.playerHwdec, value);

  Future<Result<void, LumeError>> setAudioDevice(String value) =>
      _write(SettingKeys.audioDevice, value);

  Future<Result<void, LumeError>> setVolume(int value) =>
      _write(SettingKeys.playerVolume, value);

  Future<Result<void, LumeError>> setVolumeMax(int value) =>
      _write(SettingKeys.playerVolumeMax, value);

  Future<Result<void, LumeError>> setSeekStepS(int value) =>
      _write(SettingKeys.playerSeekStepS, value);

  Future<Result<void, LumeError>> setResume(String value) {
    if (value != 'ask' && value != 'always' && value != 'never') {
      return Future.value(
        Result.failure(
          LumeError(
            code: LumeErrorCode.invalidSetting,
            message: 'Invalid player.resume value: $value',
          ),
        ),
      );
    }
    return _write(SettingKeys.playerResume, value);
  }

  Future<Result<void, LumeError>> setSubsEnabled(bool value) =>
      _write(SettingKeys.subsEnabled, value);

  Future<Result<void, LumeError>> setSubsPreferredLangs(List<String> value) =>
      _write(SettingKeys.subsPreferredLangs, value);

  Future<Result<void, LumeError>> setSubsStyle(SubtitleStyleSetting value) =>
      _write(SettingKeys.subsStyle, value.toJson());

  Future<Result<void, LumeError>> setSubsAutoLoadSidecar(bool value) =>
      _write(SettingKeys.subsAutoLoadSidecar, value);

  Future<Result<void, LumeError>> setAudioPreferredLangs(List<String> value) =>
      _write(SettingKeys.audioPreferredLangs, value);

  Future<Result<void, LumeError>> setMusicGapless(bool value) =>
      _write(SettingKeys.musicGapless, value);

  Future<Result<void, LumeError>> setMusicReplayGain(String value) {
    if (value != 'off' && value != 'track' && value != 'album') {
      return Future.value(
        Result.failure(
          LumeError(
            code: LumeErrorCode.invalidSetting,
            message: 'Invalid music.replaygain value: $value',
          ),
        ),
      );
    }
    return _write(SettingKeys.musicReplayGain, value);
  }

  /// `system` follows the OS light/dark setting; `dark` and `light` pin it.
  Future<Result<void, LumeError>> setThemeMode(String value) {
    if (value != 'system' && value != 'dark' && value != 'light') {
      return Future.value(
        Result.failure(
          LumeError(
            code: LumeErrorCode.invalidSetting,
            message: 'Invalid ui.themeMode value: $value',
          ),
        ),
      );
    }
    return _write(SettingKeys.uiThemeMode, value);
  }

  Future<Result<void, LumeError>> setEqEnabled(bool value) =>
      _write(SettingKeys.eqEnabled, value);

  Future<Result<void, LumeError>> setEqPreset(String value) =>
      _write(SettingKeys.eqPreset, value);

  Future<Result<void, LumeError>> setEqBands(List<double> value) {
    if (value.length != 10) {
      return Future.value(
        Result.failure(
          LumeError(
            code: LumeErrorCode.invalidSetting,
            message: 'eq.bands must contain 10 bands, got ${value.length}',
          ),
        ),
      );
    }
    return _write(SettingKeys.eqBands, value);
  }

  Future<Result<void, LumeError>> setEqPreamp(double value) =>
      _write(SettingKeys.eqPreamp, value);

  /// The sidebar's width when open (D-04), kept inside 200–320.
  Future<Result<void, LumeError>> setSidebarWidth(double value) =>
      _write(SettingKeys.uiSidebarWidth, value.clamp(200.0, 320.0));

  Future<Result<void, LumeError>> setSidebarCollapsed(bool value) =>
      _write(SettingKeys.uiSidebarCollapsed, value);

  /// The right panel's width (D-07), kept inside 280–480.
  Future<Result<void, LumeError>> setRightPanelWidth(double value) =>
      _write(SettingKeys.uiRightPanelWidth, value.clamp(280.0, 480.0));

  Future<Result<void, LumeError>> setMiniPlayerBounds(
    MiniPlayerBounds? value,
  ) => _write(SettingKeys.uiMiniPlayerBounds, value?.toJson());

  Future<Result<void, LumeError>> setOpenSubtitlesUsername(String? value) =>
      _write(SettingKeys.openSubtitlesUsername, value);

  /// Clears every [SettingKeys.resettable] key, so each reads as its
  /// default again.
  Future<Result<void, LumeError>> resetToDefaults() async {
    for (final key in SettingKeys.resettable) {
      final result = await _write(key, null);
      if (result.isFailure) return result;
    }
    return const Result.success(null);
  }

  /// Loads every setting into a single [AppSettings] snapshot.
  Future<Result<AppSettings, LumeError>> loadAll() async {
    try {
      final rawMap = await _db.settingsDao.getAllRaw();
      T decodeKey<T>(
        String key,
        T fallback,
        T Function(Object? decoded) convert,
      ) {
        final raw = rawMap[key];
        if (raw == null) return fallback;
        return convert(jsonDecode(raw));
      }

      return Result.success(
        AppSettings(
          defaultSpeed: decodeKey(
            SettingKeys.playerDefaultSpeed,
            _defaults.defaultSpeed,
            (v) => (v! as num).toDouble(),
          ),
          hwdec: decodeKey(
            SettingKeys.playerHwdec,
            _defaults.hwdec,
            (v) => v! as String,
          ),
          volume: decodeKey(
            SettingKeys.playerVolume,
            _defaults.volume,
            (v) => (v! as num).toInt(),
          ),
          volumeMax: decodeKey(
            SettingKeys.playerVolumeMax,
            _defaults.volumeMax,
            (v) => (v! as num).toInt(),
          ),
          seekStepS: decodeKey(
            SettingKeys.playerSeekStepS,
            _defaults.seekStepS,
            (v) => (v! as num).toInt(),
          ),
          resume: decodeKey(
            SettingKeys.playerResume,
            _defaults.resume,
            (v) => v! as String,
          ),
          subsEnabled: decodeKey(
            SettingKeys.subsEnabled,
            _defaults.subsEnabled,
            (v) => v! as bool,
          ),
          subsPreferredLangs: decodeKey(
            SettingKeys.subsPreferredLangs,
            _defaults.subsPreferredLangs,
            (v) => List<String>.from(v! as List<dynamic>),
          ),
          subsStyle: decodeKey(
            SettingKeys.subsStyle,
            _defaults.subsStyle,
            (v) => SubtitleStyleSetting.fromJson(
              Map<String, dynamic>.from(v! as Map<dynamic, dynamic>),
            ),
          ),
          subsAutoLoadSidecar: decodeKey(
            SettingKeys.subsAutoLoadSidecar,
            _defaults.subsAutoLoadSidecar,
            (v) => v! as bool,
          ),
          audioPreferredLangs: decodeKey(
            SettingKeys.audioPreferredLangs,
            _defaults.audioPreferredLangs,
            (v) => List<String>.from(v! as List<dynamic>),
          ),
          audioDevice: decodeKey(
            SettingKeys.audioDevice,
            _defaults.audioDevice,
            (v) => v! as String,
          ),
          musicGapless: decodeKey(
            SettingKeys.musicGapless,
            _defaults.musicGapless,
            (v) => v! as bool,
          ),
          musicReplayGain: decodeKey(
            SettingKeys.musicReplayGain,
            _defaults.musicReplayGain,
            (v) => v! as String,
          ),
          themeMode: decodeKey(
            SettingKeys.uiThemeMode,
            _defaults.themeMode,
            (v) => v! as String,
          ),
          sidebarWidth: decodeKey(
            SettingKeys.uiSidebarWidth,
            _defaults.sidebarWidth,
            (v) => (v! as num).toDouble().clamp(200.0, 320.0),
          ),
          sidebarCollapsed: decodeKey(
            SettingKeys.uiSidebarCollapsed,
            _defaults.sidebarCollapsed,
            (v) => v! as bool,
          ),
          rightPanelWidth: decodeKey(
            SettingKeys.uiRightPanelWidth,
            _defaults.rightPanelWidth,
            (v) => (v! as num).toDouble().clamp(280.0, 480.0),
          ),
          eqEnabled: decodeKey(
            SettingKeys.eqEnabled,
            _defaults.eqEnabled,
            (v) => v! as bool,
          ),
          eqPreset: decodeKey(
            SettingKeys.eqPreset,
            _defaults.eqPreset,
            (v) => v! as String,
          ),
          eqBands: decodeKey(
            SettingKeys.eqBands,
            _defaults.eqBands,
            (v) => (v! as List<dynamic>)
                .map((e) => (e as num).toDouble())
                .toList(growable: false),
          ),
          eqPreamp: decodeKey(
            SettingKeys.eqPreamp,
            _defaults.eqPreamp,
            (v) => (v! as num).toDouble(),
          ),
          miniPlayerBounds: decodeKey<MiniPlayerBounds?>(
            SettingKeys.uiMiniPlayerBounds,
            null,
            (v) => v == null
                ? null
                : MiniPlayerBounds.fromJson(
                    Map<String, dynamic>.from(v as Map<dynamic, dynamic>),
                  ),
          ),
          openSubtitlesUsername: decodeKey<String?>(
            SettingKeys.openSubtitlesUsername,
            null,
            (v) => v as String?,
          ),
        ),
      );
    } on Object catch (e) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.database,
          message: 'Failed to load settings',
          cause: e,
        ),
      );
    }
  }

  Future<Result<bool, LumeError>> _readBool(String key, bool fallback) =>
      _readMapped(key, fallback, (v) => v! as bool);

  Future<Result<int, LumeError>> _readInt(String key, int fallback) =>
      _readMapped(key, fallback, (v) => (v! as num).toInt());

  Future<Result<double, LumeError>> _readDouble(String key, double fallback) =>
      _readMapped(key, fallback, (v) => (v! as num).toDouble());

  Future<Result<String, LumeError>> _readString(String key, String fallback) =>
      _readMapped(key, fallback, (v) => v! as String);

  Future<Result<String?, LumeError>> _readNullableString(String key) =>
      _readMapped<String?>(key, null, (v) => v as String?);

  Future<Result<List<String>, LumeError>> _readStringList(
    String key,
    List<String> fallback,
  ) =>
      _readMapped(key, fallback, (v) => List<String>.from(v! as List<dynamic>));

  Future<Result<List<double>, LumeError>> _readDoubleList(
    String key,
    List<double> fallback,
  ) => _readMapped(
    key,
    fallback,
    (v) => (v! as List<dynamic>)
        .map((e) => (e as num).toDouble())
        .toList(growable: false),
  );

  Future<Result<T, LumeError>> _readMapped<T>(
    String key,
    T fallback,
    T Function(Object? decoded) convert,
  ) async {
    try {
      final raw = await _db.settingsDao.getRawValue(key);
      if (raw == null) return Result.success(fallback);
      final decoded = jsonDecode(raw);
      return Result.success(convert(decoded));
    } on FormatException catch (e) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.invalidSetting,
          message: 'Corrupt JSON for setting "$key"',
          cause: e,
        ),
      );
    } on Exception catch (e) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.invalidSetting,
          message: 'Invalid type for setting "$key"',
          cause: e,
        ),
      );
    } on Object catch (e) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.database,
          message: 'Failed to read setting "$key"',
          cause: e,
        ),
      );
    }
  }

  Future<Result<void, LumeError>> _write(String key, Object? value) async {
    try {
      if (value == null) {
        await _db.settingsDao.deleteKey(key);
      } else {
        await _db.settingsDao.upsertRaw(key, jsonEncode(value));
      }
      return const Result.success(null);
    } on Object catch (e) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.database,
          message: 'Failed to save setting "$key"',
          cause: e,
        ),
      );
    }
  }
}
