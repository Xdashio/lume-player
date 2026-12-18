import 'package:flutter/foundation.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/services/cover_art.dart';
import 'package:lume/services/media_session/media_session_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:path/path.dart' as p;

/// What the OS media session shows at one moment.
@immutable
class NowPlaying {
  const NowPlaying({
    required this.info,
    required this.isMusic,
    required this.playing,
    required this.position,
  });

  final NowPlayingInfo info;

  /// Music answers to the queue controller, a video to the player.
  final bool isMusic;
  final bool playing;
  final Duration position;
}

/// Works out what the OS should show, or null when nothing is open.
///
/// An open video wins. Otherwise the current song shows, even while it
/// waits (after a launch, or after a video took the player): then it
/// shows as paused where it will go on, so the play key brings it back.
/// A queue hidden at launch for being old shows nothing, like the mini bar.
/// [artDir] is the cover cache folder, once known.
NowPlaying? nowPlaying(
  PlayerState player,
  MusicPlayback music, {
  String? artDir,
}) {
  final media = player.media;
  if (player.mode == PlaybackMode.video && media != null && media.isNotEmpty) {
    return NowPlaying(
      info: NowPlayingInfo(
        title: mediaTitle(media),
        duration: player.isLoaded ? player.duration : null,
        canSkip: false,
      ),
      isMusic: false,
      playing: player.playing,
      position: player.position,
    );
  }
  // A closed or put-away queue isn't shown (UX-15).
  final track = music.hidden ? null : music.current;
  if (track == null) return null;
  final hash = track.artHash;
  return NowPlaying(
    info: NowPlayingInfo(
      title: track.title,
      artist: track.artist,
      album: track.album,
      artUri: hash == null || artDir == null
          ? null
          : coverFile(artDir, hash).uri.toString(),
      duration: Duration(milliseconds: track.durationMs),
      canSkip: true,
    ),
    isMusic: true,
    playing: music.loaded && player.playing,
    position: music.loaded ? player.position : music.resumeAt ?? Duration.zero,
  );
}

/// The file name without its extension, as the video's top bar shows it.
String mediaTitle(String media) {
  final path = media.startsWith('file://')
      ? Uri.parse(media).toFilePath()
      : media;
  final name = p.basenameWithoutExtension(path);
  return name.isEmpty ? media : name;
}
