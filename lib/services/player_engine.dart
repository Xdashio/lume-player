import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

part 'player_engine.freezed.dart';

/// Events emitted by the player engine (docs/04 — Events to observe).
@freezed
abstract class EngineEvent with _$EngineEvent {
  const factory EngineEvent.position(Duration position) = _Position;
  const factory EngineEvent.duration(Duration duration) = _Duration;
  const factory EngineEvent.buffer(double buffer) = _Buffer;
  const factory EngineEvent.playing(bool playing) = _Playing;
  const factory EngineEvent.completed() = _Completed;
  const factory EngineEvent.tracks(Tracks tracks) = _Tracks;
  const factory EngineEvent.track(Track track) = _Track;
  const factory EngineEvent.volume(double volume) = _Volume;
  const factory EngineEvent.rate(double rate) = _Rate;
  const factory EngineEvent.size(int width, int height) = _Size;
  const factory EngineEvent.error(Object error) = _Error;
  const factory EngineEvent.playlist(Playlist playlist) = _Playlist;
  const factory EngineEvent.subDelay(double delay) = _SubDelay;
}

/// Interface for a pluggable playback engine (docs/10 — Make mpv testable).
abstract interface class PlayerEngine {
  /// Stream of engine events.
  Stream<EngineEvent> get events;

  /// The underlying media_kit Player (for VideoController).
  Player get player;

  /// The video output for [player].
  ///
  /// Made with the engine, before the first open: media_kit starts the
  /// player with `vid=no`, and a file opened before any VideoController
  /// exists plays with no picture (sound only).
  VideoController get videoController;

  /// Opens a list of media paths at [index].
  Future<void> open(List<String> paths, {int index = 0});

  /// Sets a raw mpv property by name.
  Future<void> setProperty(String name, String value);

  /// Sends a raw mpv command.
  Future<void> command(List<String> args);

  /// Typed helpers.
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> setRate(double rate);
  Future<void> setVolume(double volume);
  Future<void> setAudioTrack(int? trackId);
  Future<void> setSubtitleTrack(int? trackId);

  /// Releases resources.
  Future<void> dispose();
}

// Freezed generates a whenOrNull extension. We provide a custom one with
// named parameters matching our event types for convenience.
extension EngineEventX on EngineEvent {
  T? whenOrNullCustom<T>({
    T Function(Duration position)? position,
    T Function(Duration duration)? duration,
    T Function(double buffer)? buffer,
    T Function(bool playing)? playing,
    T Function()? completed,
    T Function(Tracks tracks)? tracks,
    T Function(Track track)? track,
    T Function(double volume)? volume,
    T Function(double rate)? rate,
    T Function(int width, int height)? size,
    T Function(Object error)? error,
    T Function(Playlist playlist)? playlist,
    T Function(double delay)? subDelay,
  }) {
    return when(
      position: position ?? (_) => null,
      duration: duration ?? (_) => null,
      buffer: buffer ?? (_) => null,
      playing: playing ?? (_) => null,
      completed: completed ?? () => null,
      tracks: tracks ?? (_) => null,
      track: track ?? (_) => null,
      volume: volume ?? (_) => null,
      rate: rate ?? (_) => null,
      size: size ?? (_, _) => null,
      error: error ?? (_) => null,
      playlist: playlist ?? (_) => null,
      subDelay: subDelay ?? (_) => null,
    );
  }
}
