import 'package:flutter/foundation.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';

/// What the OS media controls can ask for (media keys, MPRIS, SMTC, Now
/// Playing). A play/pause key arrives as [play] or [pause]: each platform
/// picks one from the state Lume published.
enum MediaCommand { play, pause, next, previous, seek, stop }

/// One request from the OS media controls. [position] is set for
/// [MediaCommand.seek] only.
@immutable
class MediaCommandEvent {
  const MediaCommandEvent(this.command, [this.position]);

  final MediaCommand command;
  final Duration? position;

  @override
  bool operator ==(Object other) =>
      other is MediaCommandEvent &&
      other.command == command &&
      other.position == position;

  @override
  int get hashCode => Object.hash(command, position);

  @override
  String toString() => position == null
      ? 'MediaCommandEvent(${command.name})'
      : 'MediaCommandEvent(${command.name} $position)';
}

/// The song or video the OS shows as now playing.
@immutable
class NowPlayingInfo {
  const NowPlayingInfo({
    required this.title,
    required this.canSkip,
    this.artist,
    this.album,
    this.artUri,
    this.duration,
  });

  final String title;
  final String? artist;
  final String? album;

  /// A `file://` URI of the cover in the art cache, if there is one.
  final String? artUri;
  final Duration? duration;

  /// Whether Next and Previous are offered: the music queue has them, a
  /// video does not.
  final bool canSkip;

  @override
  bool operator ==(Object other) =>
      other is NowPlayingInfo &&
      other.title == title &&
      other.artist == artist &&
      other.album == album &&
      other.artUri == artUri &&
      other.duration == duration &&
      other.canSkip == canSkip;

  @override
  int get hashCode =>
      Object.hash(title, artist, album, artUri, duration, canSkip);

  @override
  String toString() => 'NowPlayingInfo($title, $artist, $album, $artUri)';
}

/// The OS media session (docs/05, OS media controls): MPRIS on Linux,
/// SMTC on Windows, Now Playing on macOS.
///
/// It only shows what plays and passes the OS requests on through
/// [commands]; playback itself stays with the player controllers.
abstract interface class MediaSessionService {
  /// Requests from the OS media controls.
  Stream<MediaCommandEvent> get commands;

  /// Registers the session with the OS. Until it succeeds the other calls
  /// do nothing.
  Future<Result<void, LumeError>> start();

  /// Shows [info] as now playing.
  Future<Result<void, LumeError>> publish(NowPlayingInfo info);

  /// Shows whether it plays and where it is.
  Future<Result<void, LumeError>> updatePlayback({
    required bool playing,
    required Duration position,
  });

  /// Shows that nothing is playing.
  Future<Result<void, LumeError>> clear();

  /// Leaves the OS session.
  Future<void> dispose();
}
