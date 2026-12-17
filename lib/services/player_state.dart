import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lume/services/audio_output.dart';
import 'package:lume/services/player_service.dart' show ZoomMode;
import 'package:lume/services/video_colors.dart';
import 'package:media_kit/media_kit.dart' show Tracks;

part 'player_state.freezed.dart';

/// What the one player is playing (docs/02 — One player, two modes):
/// a video on the video screen, or music with no picture (`vid=no`).
enum PlaybackMode { video, music }

/// Snapshot of the player for the UI (docs/02 — State flow).
///
/// Only fields with backing features today. colors, eq and sleepTimer
/// join in the phases that build them (docs/02).
@freezed
abstract class PlayerState with _$PlayerState {
  const factory PlayerState({
    /// Path or URI of the current playlist entry, null when nothing is open.
    String? media,

    /// Which playlist entry plays now (-1 when none). The same song can be
    /// in a queue twice, so the path alone doesn't say which.
    @Default(-1) int playlistIndex,

    /// How many entries the playlist holds: more than one when files were
    /// opened together (N moves through them, not the folder).
    @Default(0) int playlistLength,

    /// Whether the player holds a video or music (docs/02 — One player,
    /// two modes).
    @Default(PlaybackMode.video) PlaybackMode mode,
    @Default(Duration.zero) Duration position,
    @Default(Duration.zero) Duration duration,

    /// Buffered fraction 0.0–1.0.
    @Default(0.0) double buffered,
    @Default(false) bool playing,

    /// Volume 0–100 as the user set it. Boost is kept apart in
    /// [volumeBoost]; mpv gets both combined.
    @Default(100.0) double volume,

    /// Volume boost 100–600% (Playback page). 100 = no boost.
    @Default(100.0) double volumeBoost,

    /// How the picture fits the window (Playback page).
    @Default(ZoomMode.original) ZoomMode zoom,

    /// Modify colors values (docs/04).
    @Default(VideoColors()) VideoColors colors,

    /// Kept locally: mpv's `mute` has no engine event yet.
    @Default(false) bool muted,

    /// Playback rate (mpv `speed`).
    @Default(1.0) double speed,
    @Default(Tracks()) Tracks tracks,
    String? selectedAudioId,
    String? selectedSubtitleId,

    /// Subtitle delay in seconds.
    @Default(0.0) double subDelay,

    /// Audio page delay in ms (docs/04 — Audio delay); positive plays
    /// sound later.
    @Default(0) int audioDelayMs,

    /// Where the sound plays now, once known (P2-05b).
    AudioOutput? audioOutput,

    /// Delay saved for audioOutput in ms; adds to audioDelayMs.
    @Default(0) int outputDelayMs,

    /// Whether subtitles show (C key). Lume draws them, so this is UI state.
    @Default(true) bool subtitlesVisible,
    @Default(0) int width,
    @Default(0) int height,
    Object? error,
  }) = _PlayerState;

  const PlayerState._();

  /// Whether media is loaded (duration > 0).
  bool get isLoaded => duration > Duration.zero;

  /// The file couldn't be opened or played: damaged, cut short or in a
  /// format mpv can't read (P8-06). Cleared by the next open.
  bool get openFailed => error != null && !isLoaded;

  /// Playback progress 0.0–1.0.
  double get progress {
    if (duration <= Duration.zero) return 0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }
}
