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
/// What plays after the current file (docs/01 — M3 Queue).
enum QueueRepeat { off, all, one }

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

  /// Stops playback and unloads the playlist: nothing is open after it,
  /// and the playlist event reports an empty list.
  Future<void> stop();

  /// Adds [path] at the end of the playlist, without stopping what plays.
  Future<void> add(String path);

  /// Moves the playlist entry at [from] so it ends up at index [to].
  Future<void> move(int from, int to);

  /// Removes the playlist entry at [index].
  Future<void> remove(int index);

  /// Plays the playlist entry at [index].
  Future<void> jump(int index);

  /// What plays after the current file ends: the next file and then stop
  /// ([QueueRepeat.off]), the playlist again ([QueueRepeat.all]) or the same
  /// file again ([QueueRepeat.one]).
  Future<void> setRepeat(QueueRepeat mode);

  /// Sets a raw mpv property by name.
  Future<void> setProperty(String name, String value);

  /// Reads a raw mpv property as a string ('' when mpv has none).
  Future<String> getProperty(String name);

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

/// Seconds to hold sound back so it meets the picture.
///
/// mpv times each frame for the moment it hands it over, but Flutter puts
/// it on screen a little later, once its own frame is drawn. mpv's own sync
/// stat reads 0 ms the whole time, so the gap is only on the screen, and it
/// grows with how long the machine takes to draw a frame (about 25 ms at
/// 960x540 and 48 ms full window on a machine with no graphics card).
/// Measured with a flash-and-beep clip, Lume and mpv playing side by side in
/// one screen recording so the recorder's own error cancels: 0 left sound
/// 25-48 ms early, 0.05 left it up to 29 ms late, and 0.035 keeps it within
/// one 60 Hz screen refresh (+11 / -12 ms) at both sizes.
const pipelineAudioDelay = 0.035;
