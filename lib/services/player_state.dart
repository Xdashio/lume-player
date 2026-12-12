import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:media_kit/media_kit.dart' show Tracks;

part 'player_state.freezed.dart';

/// Snapshot of the player for the UI (docs/02 — State flow).
///
/// Only fields with backing features today. colors, zoom, eq and sleepTimer
/// join in the phases that build them (docs/02).
@freezed
abstract class PlayerState with _$PlayerState {
  const factory PlayerState({
    /// Path or URI of the current playlist entry, null when nothing is open.
    String? media,
    @Default(Duration.zero) Duration position,
    @Default(Duration.zero) Duration duration,

    /// Buffered fraction 0.0–1.0.
    @Default(0.0) double buffered,
    @Default(false) bool playing,

    /// Volume 0–600 (100 = normal, above = boost).
    @Default(100.0) double volume,

    /// Kept locally: mpv's `mute` has no engine event yet.
    @Default(false) bool muted,

    /// Playback rate (mpv `speed`).
    @Default(1.0) double speed,
    @Default(Tracks()) Tracks tracks,
    String? selectedAudioId,
    String? selectedSubtitleId,

    /// Subtitle delay in seconds.
    @Default(0.0) double subDelay,

    /// Whether subtitles show (C key). Lume draws them, so this is UI state.
    @Default(true) bool subtitlesVisible,
    @Default(0) int width,
    @Default(0) int height,
    Object? error,
  }) = _PlayerState;

  const PlayerState._();

  /// Whether media is loaded (duration > 0).
  bool get isLoaded => duration > Duration.zero;

  /// Playback progress 0.0–1.0.
  double get progress {
    if (duration <= Duration.zero) return 0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }
}
