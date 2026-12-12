import 'package:lume/services/player_engine.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_service.g.dart';

/// PlayerEngine provider — swap with FakeEngine in tests.
@Riverpod(keepAlive: true)
PlayerEngine playerEngine(Ref ref) {
  // Override this provider in tests with a FakeEngine.
  throw UnimplementedError(
    'playerEngineProvider must be overridden with a concrete PlayerEngine.',
  );
}

/// PlayerService wraps a PlayerEngine and exposes typed playback controls.
/// It translates UI actions to mpv calls via the engine interface.
class PlayerService {
  PlayerService(this._engine);

  final PlayerEngine _engine;

  /// The underlying engine (for VideoController access).
  PlayerEngine get engine => _engine;

  Stream<EngineEvent> get events => _engine.events;

  Future<void> open(List<String> paths, {int index = 0}) =>
      _engine.open(paths, index: index);

  Future<void> play() => _engine.play();

  Future<void> pause() => _engine.pause();

  Future<void> seek(Duration position) => _engine.seek(position);

  /// Relative seek in seconds (docs/04 — ±10s = relative).
  Future<void> seekRelative(int seconds) =>
      _engine.command(['seek', seconds.toString(), 'relative']);

  Future<void> setRate(double rate) => _engine.setRate(rate);

  Future<void> setVolume(double volume) => _engine.setVolume(volume);

  Future<void> setMute(bool mute) =>
      _engine.setProperty('mute', mute ? 'yes' : 'no');

  Future<void> setAudioTrack(int? trackId) => _engine.setAudioTrack(trackId);

  Future<void> setSubtitleTrack(int? trackId) =>
      _engine.setSubtitleTrack(trackId);

  Future<void> setSubtitleVisibility(bool visible) =>
      _engine.setProperty('sub-visibility', visible ? 'yes' : 'no');

  Future<void> addSubtitleFile(String path) =>
      _engine.command(['sub-add', path, 'select']);

  Future<void> setSubtitleDelay(double seconds) =>
      _engine.setProperty('sub-delay', seconds.toString());

  Future<void> setSubtitleSize(int size) =>
      _engine.setProperty('sub-font-size', size.toString());

  Future<void> setSubtitleColor(String hex) =>
      _engine.setProperty('sub-color', hex);

  Future<void> setSubtitleOutline(double size) =>
      _engine.setProperty('sub-border-size', size.toString());

  Future<void> setSubtitleBackground(String hexWithAlpha) async {
    await _engine.setProperty('sub-back-color', hexWithAlpha);
    await _engine.setProperty('sub-border-style', 'opaque-box');
  }

  Future<void> setSubtitlePosition(int pos) =>
      _engine.setProperty('sub-pos', pos.toString());

  Future<void> setAssStyleOverride(bool override) =>
      _engine.setProperty('sub-ass-override', override ? 'force' : 'no');

  Future<void> setZoomMode(ZoomMode mode) async {
    switch (mode) {
      case ZoomMode.original:
        await _engine.setProperty('keepaspect', 'yes');
        await _engine.setProperty('panscan', '0');
      case ZoomMode.fill:
        await _engine.setProperty('keepaspect', 'yes');
        await _engine.setProperty('panscan', '1.0');
      case ZoomMode.stretch:
        await _engine.setProperty('keepaspect', 'no');
        await _engine.setProperty('panscan', '0');
    }
  }

  Future<void> setBrightness(int value) => _applyColorFilter();
  Future<void> setContrast(int value) => _applyColorFilter();
  Future<void> setSaturation(int value) => _applyColorFilter();
  Future<void> setHue(int value) => _applyColorFilter();

  Future<void> _applyColorFilter() async {
    // docs/04: cross-platform colors via vf=lavfi=[eq=...]
    // Only attach when at least one value differs from default.
    // Defaults: brightness=0, contrast=100, saturation=100, hue=0
    // This is a placeholder — actual values come from settings/controller.
    // The controller will call setProperty('vf', ...) with the composed filter.
    // Here we just expose the capability.
  }

  Future<void> setEqualizer(List<double> bands, double preamp) async {
    // docs/04: 10 bands + preamp via af=lavfi=[volume=...,equalizer=...]
    // This is a placeholder — controller builds the filter string.
  }

  Future<void> clearEqualizer() => _engine.setProperty('af', '');

  Future<void> next() => _engine.command(['playlist-next', 'weak']);
  Future<void> previous() => _engine.command(['playlist-prev', 'weak']);

  Future<void> screenshot() => _engine.command(['screenshot']);

  /// Saves the current video frame, without subtitles or OSD, to [path].
  /// mpv picks the image format from the file extension.
  Future<void> screenshotToFile(String path) =>
      _engine.command(['screenshot-to-file', path, 'video']);

  Future<void> frameStep() => _engine.command(['frame-step']);
  Future<void> frameBackStep() => _engine.command(['frame-back-step']);

  Future<void> dispose() => _engine.dispose();
}

/// Zoom mode for the video (docs/04 — Zoom).
enum ZoomMode { original, fill, stretch }

/// Provides a PlayerService over the active PlayerEngine.
@Riverpod(keepAlive: true)
PlayerService playerService(Ref ref) {
  final engine = ref.watch(playerEngineProvider);
  return PlayerService(engine);
}
