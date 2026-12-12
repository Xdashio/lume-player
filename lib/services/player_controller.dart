import 'dart:async';

import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:media_kit/media_kit.dart' show Playlist, Track;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_controller.g.dart';

/// Position and buffer reach the UI at most 4 times a second (docs/02).
const positionThrottle = Duration(milliseconds: 250);

/// Lowest and highest playback rate (docs/04 — Speed).
const minRate = 0.1;
const maxRate = 4.0;

/// Owns [PlayerState] for the UI (docs/02 — State flow).
///
/// mpv events → PlayerService → this controller → widgets.
/// User actions → this controller → PlayerService → mpv.
/// The controller never talks to the engine directly.
@Riverpod(keepAlive: true)
class PlayerController extends _$PlayerController {
  Timer? _throttle;
  Duration? _pendingPosition;
  double? _pendingBuffered;

  PlayerService get _service => ref.read(playerServiceProvider);

  @override
  PlayerState build() {
    final service = ref.watch(playerServiceProvider);
    final subscription = service.events.listen(_onEvent);
    ref.onDispose(() {
      _throttle?.cancel();
      _throttle = null;
      _pendingPosition = null;
      _pendingBuffered = null;
      unawaited(subscription.cancel());
    });
    return const PlayerState();
  }

  // ---------------------------------------------------------------- events

  void _onEvent(EngineEvent event) {
    if (!ref.mounted) return;
    event.whenOrNullCustom<void>(
      position: (v) => _queue(position: v),
      buffer: (v) => _queue(buffered: v),
      duration: (v) => state = state.copyWith(duration: v),
      playing: (v) => state = state.copyWith(playing: v),
      completed: () => state = state.copyWith(playing: false),
      tracks: (v) => state = state.copyWith(tracks: v),
      track: _onTrack,
      volume: (v) => state = state.copyWith(volume: v),
      rate: (v) => state = state.copyWith(speed: v),
      size: (w, h) => state = state.copyWith(width: w, height: h),
      error: (v) => state = state.copyWith(error: v),
      playlist: _onPlaylist,
      subDelay: (v) => state = state.copyWith(subDelay: v),
    );
  }

  void _onTrack(Track track) {
    state = state.copyWith(
      selectedAudioId: track.audio.id,
      selectedSubtitleId: track.subtitle.id,
    );
  }

  void _onPlaylist(Playlist playlist) {
    final medias = playlist.medias;
    final index = playlist.index;
    final media = index >= 0 && index < medias.length
        ? medias[index].uri
        : null;
    if (media == state.media) return;
    // A new file: drop the old one's times so nothing reads them as the
    // new file's. mpv sends the new duration once the file loads.
    _pendingPosition = null;
    state = state.copyWith(
      media: media,
      position: Duration.zero,
      duration: Duration.zero,
      buffered: 0,
    );
  }

  /// Holds the newest position/buffer and flushes both together, so the UI
  /// rebuilds at most once per [positionThrottle].
  void _queue({Duration? position, double? buffered}) {
    if (position != null) _pendingPosition = position;
    if (buffered != null) _pendingBuffered = buffered;
    if (_throttle?.isActive ?? false) return;
    _throttle = Timer(positionThrottle, _flush);
  }

  void _flush() {
    if (!ref.mounted) return;
    final position = _pendingPosition;
    final buffered = _pendingBuffered;
    _pendingPosition = null;
    _pendingBuffered = null;
    if (position == null && buffered == null) return;
    state = state.copyWith(
      position: position ?? state.position,
      buffered: (buffered ?? state.buffered).clamp(0.0, 1.0),
    );
  }

  // --------------------------------------------------------------- actions

  /// Opens [paths] as the playlist and plays the first (docs/04).
  ///
  /// Clears any earlier error so the new file starts clean.
  Future<void> open(List<String> paths) async {
    if (paths.isEmpty) return;
    // Start clean, so reopening the file already loaded still reads as a
    // new open (resume, history).
    _pendingPosition = null;
    state = state.copyWith(
      error: null,
      media: null,
      position: Duration.zero,
      duration: Duration.zero,
      buffered: 0,
    );
    await _service.open(paths);
  }

  /// Loads the subtitle file at [path] on top of the current video and
  /// selects it (docs/07 — drag a subtitle onto the video).
  Future<void> addSubtitle(String path) => _service.addSubtitleFile(path);

  /// Saves the current video frame to [path] (Home thumbnails, docs/07).
  Future<void> saveFrame(String path) => _service.screenshotToFile(path);

  /// Toggles playback from the current state (docs/04 — Play / pause).
  Future<void> playOrPause() =>
      state.playing ? _service.pause() : _service.play();

  /// Seeks to [position], clamped to the media, and shows it at once.
  Future<void> seek(Duration position) async {
    final target = _clamp(position);
    _showPosition(target);
    await _service.seek(target);
  }

  /// Seeks by [seconds] (±10 for the arrow keys) and shows it at once.
  Future<void> seekRelative(int seconds) async {
    _showPosition(_clamp(state.position + Duration(seconds: seconds)));
    await _service.seekRelative(seconds);
  }

  /// Sets volume 0–100. Boost above 100 arrives with the panel (phase 2).
  Future<void> setVolume(double volume) async {
    final value = volume.clamp(0.0, 100.0);
    state = state.copyWith(volume: value);
    await _service.setVolume(value);
  }

  /// Flips mute. mpv's `mute` has no event, so the state is set here.
  Future<void> toggleMute() async {
    final muted = !state.muted;
    state = state.copyWith(muted: muted);
    await _service.setMute(muted);
  }

  /// Sets playback rate, clamped to [minRate]–[maxRate].
  Future<void> setRate(double rate) async {
    final value = rate.clamp(minRate, maxRate);
    state = state.copyWith(speed: value);
    await _service.setRate(value);
  }

  /// Drops any queued position so a stale mpv update can't undo the seek.
  void _showPosition(Duration position) {
    _pendingPosition = null;
    state = state.copyWith(position: position);
  }

  Duration _clamp(Duration position) {
    if (position < Duration.zero) return Duration.zero;
    if (state.duration > Duration.zero && position > state.duration) {
      return state.duration;
    }
    return position;
  }
}
