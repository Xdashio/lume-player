import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';

/// A play counts once this much of a song has played (P6-01).
const maxPlayCountAfter = Duration(minutes: 4);

/// How long a song plays before it counts as played: half of it, or
/// [maxPlayCountAfter] for long ones. Skipping through doesn't count.
Duration playCountsAfter(Duration length) {
  final half = length ~/ 2;
  return half < maxPlayCountAfter ? half : maxPlayCountAfter;
}

/// The music in the player (docs/02 — One player, two modes).
@immutable
class MusicPlayback {
  const MusicPlayback({
    this.tracks = const [],
    this.index = -1,
    this.loaded = false,
    this.playing = false,
    this.resumeAt,
  });

  /// The songs being played, in play order.
  final List<Track> tracks;

  /// Which of [tracks] plays now.
  final int index;

  /// Whether the music is in the player. A video takes the player, and
  /// the music then waits at [resumeAt].
  final bool loaded;
  final bool playing;

  /// Where the song was when a video took the player.
  final Duration? resumeAt;

  /// The song playing now (or waiting, after a video), if any.
  Track? get current =>
      index >= 0 && index < tracks.length ? tracks[index] : null;

  MusicPlayback copyWith({
    List<Track>? tracks,
    int? index,
    bool? loaded,
    bool? playing,
    Duration? Function()? resumeAt,
  }) => MusicPlayback(
    tracks: tracks ?? this.tracks,
    index: index ?? this.index,
    loaded: loaded ?? this.loaded,
    playing: playing ?? this.playing,
    resumeAt: resumeAt == null ? this.resumeAt : resumeAt(),
  );
}

/// Plays music on the one player (P6-01): a list of songs as mpv's
/// playlist with no picture, so mpv plays them gapless with the next one
/// loaded ahead. Counts plays (`play_count`, `last_played_at`), and keeps
/// the place when a video takes the player.
final musicPlaybackProvider =
    NotifierProvider<MusicPlaybackController, MusicPlayback>(
      MusicPlaybackController.new,
    );

class MusicPlaybackController extends Notifier<MusicPlayback> {
  /// Whether the song at the current index has been counted this play.
  bool _counted = false;

  /// Where the music was at the last player update.
  Duration _position = Duration.zero;

  /// Position to seek to once the reopened song has loaded.
  Duration? _seekOnLoad;

  PlayerController get _player => ref.read(playerControllerProvider.notifier);

  @override
  MusicPlayback build() {
    ref
      ..listen<PlayerState>(playerControllerProvider, _onPlayer)
      ..listen<AsyncValue<AppSettings>>(appSettingsControllerProvider, (
        previous,
        next,
      ) {
        final before = previous?.value;
        final now = next.value;
        // The first load is applied by the next play.
        if (before == null || now == null) return;
        if (before.musicReplayGain == now.musicReplayGain &&
            before.musicGapless == now.musicGapless) {
          return;
        }
        unawaited(_applyOptions(now));
      });
    return const MusicPlayback();
  }

  /// Plays [tracks] from the one at [index], or all of them in a random
  /// order with [shuffle].
  Future<void> play(
    List<Track> tracks, {
    int index = 0,
    bool shuffle = false,
    math.Random? random,
  }) async {
    if (tracks.isEmpty) return;
    var list = tracks;
    var at = index.clamp(0, tracks.length - 1);
    if (shuffle) {
      list = [...tracks]..shuffle(random);
      at = 0;
    }
    _counted = false;
    _seekOnLoad = null;
    state = MusicPlayback(tracks: List.unmodifiable(list), index: at);
    await _open(at);
  }

  /// Plays or pauses the music. After a video took the player, the music
  /// comes back where it stopped.
  Future<void> toggle() async {
    if (state.current == null) return;
    if (!state.loaded) return resume();
    if (ref.read(playerControllerProvider).playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  /// Opens the music again where it was when a video took the player.
  Future<void> resume() async {
    if (state.current == null || state.loaded) return;
    final at = state.resumeAt;
    _seekOnLoad = at != null && at > Duration.zero ? at : null;
    state = state.copyWith(resumeAt: () => null);
    await _open(state.index);
  }

  Future<void> _open(int index) async {
    final settings = await _settings();
    if (settings != null) await _applyOptions(settings);
    if (!ref.mounted) return;
    // Loaded only now: until openMusic switches the player to music, its
    // updates are still the video's.
    state = state.copyWith(loaded: true, playing: false);
    await _player.openMusic([
      for (final track in state.tracks) track.path,
    ], index: index);
  }

  Future<AppSettings?> _settings() async {
    try {
      return await ref.read(appSettingsControllerProvider.future);
    } on Object {
      return null;
    }
  }

  Future<void> _applyOptions(AppSettings settings) => ref
      .read(playerServiceProvider)
      .setMusicOptions(
        replayGain: settings.musicReplayGain,
        gapless: settings.musicGapless,
      );

  void _onPlayer(PlayerState? previous, PlayerState next) {
    if (!state.loaded) return;
    if (next.mode != PlaybackMode.music) {
      // A video took the player: music waits where it was.
      state = state.copyWith(
        loaded: false,
        playing: false,
        resumeAt: () => _position,
      );
      return;
    }
    final media = next.media;
    if (media == null) return;

    final index = _indexOf(media);
    if (index == -1) return;
    if (index != state.index) {
      _counted = false;
      _position = Duration.zero;
      state = state.copyWith(index: index);
    }
    if (next.playing != state.playing) {
      state = state.copyWith(playing: next.playing);
    }
    _position = next.position;

    final seek = _seekOnLoad;
    if (seek != null && next.isLoaded) {
      _seekOnLoad = null;
      unawaited(_player.seek(seek));
      return;
    }
    _maybeCount(next);
  }

  /// Where [path] is in the list, looking from the current song on, as
  /// the player moves forward.
  int _indexOf(String path) {
    final tracks = state.tracks;
    for (var step = 0; step < tracks.length; step++) {
      final i = (state.index + step) % tracks.length;
      if (tracks[i].path == path) return i;
    }
    return -1;
  }

  void _maybeCount(PlayerState player) {
    final track = state.current;
    if (_counted || track == null || !player.isLoaded) return;
    if (player.position < playCountsAfter(player.duration)) return;
    _counted = true;
    unawaited(
      ref
          .read(appDatabaseProvider)
          .libraryDao
          .markPlayed(track.id, DateTime.now()),
    );
  }
}
