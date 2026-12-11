import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_controller.g.dart';

/// Throttle interval for position updates (docs/04 — Events to observe).
const _positionThrottle = Duration(milliseconds: 200);

/// PlayerController manages player state by consuming [PlayerEngine.events]
/// and exposing a reactive snapshot for the UI.
///
/// It throttles high-frequency events (position, buffer) to avoid
/// excessive widget rebuilds.
class PlayerController extends ChangeNotifier {
  PlayerController(this._engine) {
    _subscription = _engine.events.listen(_onEvent);
  }

  final PlayerEngine _engine;
  late final StreamSubscription<EngineEvent> _subscription;

  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _buffer = 0;
  bool _playing = false;
  double _volume = 100;
  double _rate = 1;
  // Tracks and Track from media_kit - use dynamic to avoid generator issues
  dynamic _tracks;
  dynamic _track;
  int _width = 0;
  int _height = 0;
  Object? _error;
  dynamic _playlist;
  double _subDelay = 0;

  Timer? _positionThrottleTimer;
  Duration _pendingPosition = Duration.zero;
  double _pendingBuffer = 0;

  /// Current playback position (throttled).
  Duration get position => _position;

  /// Total media duration.
  Duration get duration => _duration;

  /// Buffered fraction 0.0–1.0 (throttled).
  double get buffer => _buffer;

  /// Whether playback is active.
  bool get playing => _playing;

  /// Current volume 0–600.
  double get volume => _volume;

  /// Current playback rate.
  double get rate => _rate;

  /// Available tracks.
  dynamic get tracks => _tracks;

  /// Currently selected track.
  dynamic get track => _track;

  /// Video width.
  int get width => _width;

  /// Video height.
  int get height => _height;

  /// Last error, if any.
  Object? get error => _error;

  /// Current playlist.
  dynamic get playlist => _playlist;

  /// Subtitle delay in seconds.
  double get subDelay => _subDelay;

  /// Whether media is loaded (duration > 0).
  bool get isLoaded => _duration > Duration.zero;

  /// Playback progress 0.0–1.0.
  double get progress {
    if (_duration <= Duration.zero) return 0;
    return _position.inMilliseconds / _duration.inMilliseconds;
  }

  void _onEvent(EngineEvent event) {
    event.whenOrNullCustom(
      position: _throttlePosition,
      duration: _setDuration,
      buffer: _throttleBuffer,
      playing: _setPlaying,
      completed: () => _setPlaying(false),
      tracks: _setTracks,
      track: _setTrack,
      volume: _setVolume,
      rate: _setRate,
      size: _setSize,
      error: _setError,
      playlist: _setPlaylist,
      subDelay: _setSubDelay,
    );
  }

  void _throttlePosition(Duration v) {
    _pendingPosition = v;
    if (_positionThrottleTimer?.isActive ?? false) return;
    _positionThrottleTimer = Timer(_positionThrottle, () {
      _position = _pendingPosition;
      notifyListeners();
    });
  }

  void _throttleBuffer(double v) {
    _pendingBuffer = v;
    if (_positionThrottleTimer?.isActive ?? false) return;
    _positionThrottleTimer = Timer(_positionThrottle, () {
      _buffer = _pendingBuffer.clamp(0.0, 1.0);
      notifyListeners();
    });
  }

  void _setDuration(Duration v) {
    _duration = v;
    notifyListeners();
  }

  void _setPlaying(bool v) {
    _playing = v;
    notifyListeners();
  }

  void _setVolume(double v) {
    _volume = v;
    notifyListeners();
  }

  void _setRate(double v) {
    _rate = v;
    notifyListeners();
  }

  void _setTracks(dynamic v) {
    _tracks = v;
    notifyListeners();
  }

  void _setTrack(dynamic v) {
    _track = v;
    notifyListeners();
  }

  void _setSize(int w, int h) {
    _width = w;
    _height = h;
    notifyListeners();
  }

  void _setError(Object? v) {
    _error = v;
    notifyListeners();
  }

  void _setPlaylist(dynamic v) {
    _playlist = v;
    notifyListeners();
  }

  void _setSubDelay(double v) {
    _subDelay = v;
    notifyListeners();
  }

  Duration _clampPosition(Duration position) {
    if (position < Duration.zero) return Duration.zero;
    if (position > _duration) return _duration;
    return position;
  }

  /// Seeks to [position] and immediately updates local state for responsive UI.
  Future<void> seek(Duration position) async {
    _position = _clampPosition(position);
    notifyListeners();
    await _engine.seek(position);
  }

  /// Seeks relatively by [seconds] and immediately updates local state.
  Future<void> seekRelative(int seconds) async {
    final newPos = _position + Duration(seconds: seconds);
    _position = _clampPosition(newPos);
    notifyListeners();
    await _engine.command(['seek', seconds.toString(), 'relative']);
  }

  @override
  void dispose() {
    _positionThrottleTimer?.cancel();
    _subscription.cancel();
    super.dispose();
  }
}

/// Provides the [PlayerController] for the active [PlayerEngine].
@Riverpod(keepAlive: true)
PlayerController playerController(Ref ref) {
  final engine = ref.watch(playerEngineProvider);
  return PlayerController(engine);
}
