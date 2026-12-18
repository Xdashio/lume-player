import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/open_files/application/loose_tracks.dart';
import 'package:lume/features/queue/application/queue_store.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';

export 'package:lume/services/player_engine.dart' show QueueRepeat;

/// A play counts once this much of a song has played (P6-01).
const maxPlayCountAfter = Duration(minutes: 4);

/// How long a song plays before it counts as played: half of it, or
/// [maxPlayCountAfter] for long ones. Skipping through doesn't count.
Duration playCountsAfter(Duration length) {
  final half = length ~/ 2;
  return half < maxPlayCountAfter ? half : maxPlayCountAfter;
}

/// The queue and the music in the player (docs/02 — One player, two
/// modes; docs/01 — M3 Queue).
@immutable
class MusicPlayback {
  const MusicPlayback({
    this.tracks = const [],
    this.entryKeys,
    this.index = -1,
    this.loaded = false,
    this.playing = false,
    this.resumeAt,
    this.shuffle = false,
    this.repeat = QueueRepeat.off,
    this.hidden = false,
  });

  /// The queue, in play order. The same song can be in it twice.
  final List<Track> tracks;

  /// One id per entry of [tracks], so two copies of a song stay apart.
  /// Left out, the entries are numbered in order.
  final List<int>? entryKeys;

  List<int> get keys => entryKeys ?? List.generate(tracks.length, (i) => i);

  /// Which of [tracks] plays now.
  final int index;

  /// Whether the music is in the player. A video takes the player, and
  /// the music then waits at [resumeAt]; after a launch the saved queue
  /// waits the same way.
  final bool loaded;
  final bool playing;

  /// Where the song was when a video took the player. It stays set after
  /// the music opens again until the player has got back there, so the
  /// mini bar doesn't show 0:00 while the song loads.
  final Duration? resumeAt;

  /// Whether the songs after the current one play in a random order.
  final bool shuffle;
  final QueueRepeat repeat;

  /// Whether the queue was put away at launch because it last played long
  /// ago ([MusicPlaybackController.staleAfter]). It stays in the Queue
  /// page, but the mini bar and the OS controls leave it out until music
  /// plays or the queue changes.
  final bool hidden;

  /// The song playing now (or waiting), if any.
  Track? get current =>
      index >= 0 && index < tracks.length ? tracks[index] : null;

  /// Whether Next has a song to go to.
  bool get hasNext =>
      current != null &&
      (index + 1 < tracks.length || repeat == QueueRepeat.all);

  /// How many songs come after the current one.
  int get upNextCount => current == null ? 0 : tracks.length - index - 1;

  MusicPlayback copyWith({
    List<Track>? tracks,
    List<int>? keys,
    int? index,
    bool? loaded,
    bool? playing,
    Duration? Function()? resumeAt,
    bool? shuffle,
    QueueRepeat? repeat,
    bool? hidden,
  }) => MusicPlayback(
    tracks: tracks ?? this.tracks,
    entryKeys: keys ?? entryKeys,
    index: index ?? this.index,
    loaded: loaded ?? this.loaded,
    playing: playing ?? this.playing,
    resumeAt: resumeAt == null ? this.resumeAt : resumeAt(),
    shuffle: shuffle ?? this.shuffle,
    repeat: repeat ?? this.repeat,
    hidden: hidden ?? this.hidden,
  );
}

/// Plays music on the one player (P6-01) and keeps the queue (P6-02):
/// the queue is mpv's playlist with no picture, so mpv plays it gapless
/// with the next song loaded ahead. Changes to the queue go to the open
/// playlist entry by entry; it is never reopened while it plays (docs/04).
/// Counts plays (`play_count`, `last_played_at`), keeps the place when a
/// video takes the player, and saves the queue for the next launch.
final musicPlaybackProvider =
    NotifierProvider<MusicPlaybackController, MusicPlayback>(
      MusicPlaybackController.new,
    );

class MusicPlaybackController extends Notifier<MusicPlayback> {
  /// Saved after a change settles.
  static const saveDelay = Duration(milliseconds: 500);

  /// While a song plays its place is saved this often.
  static const savePositionEvery = Duration(seconds: 10);

  /// A saved queue that last played longer ago than this comes back
  /// hidden at launch ([MusicPlayback.hidden]).
  static const staleAfter = Duration(hours: 24);

  /// When music last played, saved with the queue.
  DateTime? _playedAt;

  /// What [close] took away, for [undoClose].
  ({MusicPlayback music, List<int>? unshuffled})? _closed;

  /// Whether the song at the current index has been counted this play.
  bool _counted = false;

  /// Where the music was at the last player update.
  Duration _position = Duration.zero;

  /// Position to seek to once the reopened song has loaded.
  Duration? _seekOnLoad;

  /// The play order before shuffle, by entry key.
  List<int>? _unshuffled;
  int _nextKey = 0;
  Timer? _saveTimer;
  Duration _savedPosition = Duration.zero;

  PlayerController get _player => ref.read(playerControllerProvider.notifier);
  PlayerService get _service => ref.read(playerServiceProvider);
  QueueStore get _store => QueueStore(ref.read(appDatabaseProvider));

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
      })
      ..onDispose(() => _saveTimer?.cancel());
    return const MusicPlayback();
  }

  List<int> _newKeys(int count) => [for (var i = 0; i < count; i++) _nextKey++];

  // ------------------------------------------------------------ playing

  /// Plays [tracks] from the one at [index]. With [shuffle] (an album's
  /// Shuffle button) all of them play in a random order. While shuffle is
  /// on, the picked song plays first and the rest in a random order.
  Future<void> play(
    List<Track> tracks, {
    int index = 0,
    bool shuffle = false,
    math.Random? random,
  }) async {
    if (tracks.isEmpty) return;
    final keys = _newKeys(tracks.length);
    final at = index.clamp(0, tracks.length - 1);
    final shuffled = shuffle || state.shuffle;
    var picks = [for (var i = 0; i < tracks.length; i++) i];
    if (shuffle) {
      picks.shuffle(random);
    } else if (shuffled) {
      picks = [at, ...(picks..removeAt(at))..shuffle(random)];
    }
    _unshuffled = shuffled ? keys : null;
    _counted = false;
    _seekOnLoad = null;
    state = MusicPlayback(
      tracks: List.unmodifiable([for (final i in picks) tracks[i]]),
      entryKeys: List.unmodifiable([for (final i in picks) keys[i]]),
      index: shuffled ? 0 : at,
      shuffle: shuffled,
      repeat: state.repeat,
    );
    await _open(state.index);
    _scheduleSave();
  }

  /// Plays [track] now, ahead of the rest of the queue.
  Future<void> playNow(Track track) async {
    if (state.current == null) return play([track]);
    await _insert([track], state.index + 1);
    await playAt(state.index + 1);
  }

  /// Puts [tracks] right after the current song.
  Future<void> playNext(List<Track> tracks) async {
    if (state.current == null) return play(tracks);
    await _insert(tracks, state.index + 1);
  }

  /// Puts [tracks] at the end of the queue.
  Future<void> addToQueue(List<Track> tracks) async {
    if (state.current == null) return play(tracks);
    await _insert(tracks, state.tracks.length);
  }

  /// Plays the queue entry at [index].
  Future<void> playAt(int index) async {
    if (index < 0 || index >= state.tracks.length) return;
    if (!state.loaded) {
      _counted = false;
      _seekOnLoad = null;
      state = state.copyWith(index: index, resumeAt: () => null);
      await _open(index);
    } else {
      await _service.playPlaylistEntry(index);
    }
    _scheduleSave();
  }

  /// Plays or pauses the music. After a video took the player, or after
  /// a launch, the music comes back where it stopped.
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
    if (_seekOnLoad == null) state = state.copyWith(resumeAt: () => null);
    await _open(state.index);
  }

  /// Plays the next song. After the last one, repeat-all starts the queue
  /// over; otherwise nothing happens.
  Future<void> next() async {
    final n = state.tracks.length;
    if (state.current == null) return;
    if (state.index + 1 < n) return playAt(state.index + 1);
    if (state.repeat == QueueRepeat.all) return playAt(0);
  }

  /// Past the first few seconds, starts the song again; before that,
  /// plays the song before it (the last one with repeat-all on).
  Future<void> previous() async {
    if (state.current == null) return;
    final at = state.resumeAt ?? (state.loaded ? _position : Duration.zero);
    if (at > restartAfter) return seek(Duration.zero);
    if (state.index > 0) return playAt(state.index - 1);
    if (state.repeat == QueueRepeat.all && state.tracks.length > 1) {
      return playAt(state.tracks.length - 1);
    }
    await seek(Duration.zero);
  }

  /// How far into a song Previous starts it again instead of going back.
  static const restartAfter = Duration(seconds: 3);

  /// Moves within the current song. While the music waits (after a video
  /// or a launch) the place is kept for when it plays again.
  Future<void> seek(Duration position) async {
    if (state.current == null) return;
    final at = position < Duration.zero ? Duration.zero : position;
    if (state.loaded) {
      _position = at;
      _seekOnLoad = null;
      if (state.resumeAt != null) state = state.copyWith(resumeAt: () => null);
      await _player.seek(at);
    } else {
      state = state.copyWith(resumeAt: () => at);
    }
    _scheduleSave();
  }

  // ------------------------------------------------------- queue edits

  Future<void> _insert(List<Track> tracks, int at) async {
    if (tracks.isEmpty) return;
    _wake();
    final keys = _newKeys(tracks.length);
    final end = state.tracks.length;
    state = state.copyWith(
      tracks: List.unmodifiable([
        ...state.tracks.sublist(0, at),
        ...tracks,
        ...state.tracks.sublist(at),
      ]),
      keys: List.unmodifiable([
        ...state.keys.sublist(0, at),
        ...keys,
        ...state.keys.sublist(at),
      ]),
      index: at <= state.index ? state.index + tracks.length : state.index,
    );
    // Songs added while shuffled play where they were put; turning
    // shuffle off puts them after the rest.
    final unshuffled = _unshuffled;
    if (unshuffled != null) _unshuffled = [...unshuffled, ...keys];
    if (state.loaded) {
      for (var k = 0; k < tracks.length; k++) {
        await _service.addToPlaylist(tracks[k].path);
        if (end + k != at + k) {
          await _service.movePlaylistEntry(end + k, at + k);
        }
      }
    }
    _scheduleSave();
  }

  /// Moves the queue entry at [from] so it ends up at [to].
  Future<void> move(int from, int to) async {
    final n = state.tracks.length;
    if (from < 0 || from >= n || to < 0 || to >= n || from == to) return;
    final tracks = [...state.tracks];
    final keys = [...state.keys];
    tracks.insert(to, tracks.removeAt(from));
    keys.insert(to, keys.removeAt(from));
    final i = state.index;
    var index = i;
    if (from == i) {
      index = to;
    } else if (from < i && to >= i) {
      index = i - 1;
    } else if (from > i && to <= i) {
      index = i + 1;
    }
    state = state.copyWith(
      tracks: List.unmodifiable(tracks),
      keys: List.unmodifiable(keys),
      index: index,
    );
    if (state.loaded) await _service.movePlaylistEntry(from, to);
    _scheduleSave();
  }

  /// Takes the entry at [index] out of the queue. The song playing now
  /// stays: skip it first.
  Future<void> remove(int index) async {
    final n = state.tracks.length;
    if (index < 0 || index >= n) return;
    if (index == state.index && state.loaded) return;
    final tracks = [...state.tracks]..removeAt(index);
    final keys = [...state.keys];
    final key = keys.removeAt(index);
    _unshuffled?.remove(key);
    if (tracks.isEmpty) {
      _unshuffled = null;
      state = MusicPlayback(shuffle: state.shuffle, repeat: state.repeat);
      _scheduleSave();
      return;
    }
    final wasCurrent = index == state.index;
    var at = state.index;
    if (index < at) at--;
    if (wasCurrent) {
      // A waiting song was taken out: the next one waits instead.
      at = at.clamp(0, tracks.length - 1);
      _counted = false;
    }
    state = state.copyWith(
      tracks: List.unmodifiable(tracks),
      keys: List.unmodifiable(keys),
      index: at,
      resumeAt: wasCurrent ? () => null : null,
    );
    if (state.loaded) await _service.removePlaylistEntry(index);
    _scheduleSave();
  }

  /// Empties the queue but for the song playing now.
  Future<void> clear() async {
    final current = state.current;
    if (current == null) return;
    final i = state.index;
    final n = state.tracks.length;
    final key = state.keys[i];
    _cleared = (
      key: key,
      before: state.tracks.sublist(0, i),
      after: state.tracks.sublist(i + 1),
    );
    state = state.copyWith(
      tracks: List.unmodifiable([current]),
      keys: List.unmodifiable([key]),
      index: 0,
    );
    if (_unshuffled != null) _unshuffled = [key];
    if (state.loaded) {
      for (var j = n - 1; j > i; j--) {
        await _service.removePlaylistEntry(j);
      }
      for (var j = i - 1; j >= 0; j--) {
        await _service.removePlaylistEntry(j);
      }
    }
    _scheduleSave();
  }

  /// Puts back what the last [clear] took out, around the same song, if
  /// it still plays (the Undo on the "Queue cleared" toast, UX-05). Songs
  /// added since stay after the ones put back.
  Future<void> undoClear() async {
    final cleared = _cleared;
    _cleared = null;
    if (cleared == null || state.current == null) return;
    if (state.keys[state.index] != cleared.key) return;
    await _insert(cleared.after, state.index + 1);
    await _insert(cleared.before, 0);
  }

  /// What the last [clear] took out, for [undoClear].
  ({int key, List<Track> before, List<Track> after})? _cleared;

  /// Turns shuffle on (the songs after the current one go in a random
  /// order) or off (they go back to the order they came in).
  Future<void> toggleShuffle({math.Random? random}) async {
    final on = !state.shuffle;
    if (state.current == null) {
      state = state.copyWith(shuffle: on);
      _scheduleSave();
      return;
    }
    final i = state.index;
    final keys = state.keys;
    final played = keys.sublist(0, i + 1);
    final upNext = keys.sublist(i + 1);
    var order = keys;
    if (on) {
      _unshuffled = [...keys];
      order = [
        ...played,
        ...([...upNext]..shuffle(random)),
      ];
    } else {
      final before = _unshuffled;
      _unshuffled = null;
      if (before != null) {
        int rank(int key) {
          final r = before.indexOf(key);
          return r == -1 ? before.length : r;
        }

        order = [...played, ...sortedStable(upNext, rank)];
      }
    }
    final byKey = {
      for (var j = 0; j < keys.length; j++) keys[j]: state.tracks[j],
    };
    final moves = planMoves(keys, order);
    state = state.copyWith(
      tracks: List.unmodifiable([for (final k in order) byKey[k]!]),
      keys: List.unmodifiable(order),
      shuffle: on,
    );
    if (state.loaded) {
      for (final (from, to) in moves) {
        await _service.movePlaylistEntry(from, to);
      }
    }
    _scheduleSave();
  }

  /// Off, then the whole queue again, then the same song again.
  Future<void> cycleRepeat() => setRepeat(
    QueueRepeat.values[(state.repeat.index + 1) % QueueRepeat.values.length],
  );

  Future<void> setRepeat(QueueRepeat mode) async {
    state = state.copyWith(repeat: mode);
    if (state.loaded) await _service.setRepeat(mode);
    _scheduleSave();
  }

  // ------------------------------------------------------------ closing

  /// Takes the paused song and its queue away, so the mini bar and the OS
  /// controls go (the mini bar's close button). Nothing happens while it
  /// plays. [undoClose] brings it back.
  Future<void> close() async {
    final music = state;
    if (music.current == null || music.playing) return;
    final at = music.resumeAt ?? (music.loaded ? _position : Duration.zero);
    _closed = (
      music: music.copyWith(loaded: false, playing: false, resumeAt: () => at),
      unshuffled: _unshuffled,
    );
    _unshuffled = null;
    _seekOnLoad = null;
    state = MusicPlayback(repeat: music.repeat);
    if (music.loaded) await _service.stop();
    await save();
  }

  /// Brings back what [close] took away, waiting where it was, unless
  /// other music started since.
  Future<void> undoClose() async {
    final closed = _closed;
    _closed = null;
    if (closed == null || state.current != null) return;
    _unshuffled = closed.unshuffled;
    state = closed.music.copyWith(hidden: false);
    await save();
  }

  // ---------------------------------------------------------- launching

  /// Brings back the queue saved last time, waiting (paused) on the song
  /// it was at, unless music started since. A queue that last played
  /// more than [staleAfter] before [now] comes back hidden.
  Future<void> restore({DateTime? now}) async {
    final QueueSnapshot? saved;
    final ({List<Track> tracks, List<int> from}) found;
    try {
      saved = await _store.load();
      if (saved == null || saved.trackIds.isEmpty) return;
      found = await _store.tracksFor(saved.trackIds);
    } on Object {
      return;
    }
    if (!ref.mounted || state.current != null || found.tracks.isEmpty) {
      return;
    }
    // Songs gone from the library drop out; the one that was playing, or
    // the next one still there, waits.
    var index = found.from.indexWhere((i) => i >= saved!.index);
    final keptCurrent = index != -1 && found.from[index] == saved.index;
    if (index == -1) index = found.tracks.length - 1;
    final keys = _newKeys(found.tracks.length);
    _unshuffled = saved.shuffle ? keys : null;
    _playedAt = saved.playedAt;
    final playedAt = saved.playedAt;
    state = MusicPlayback(
      // A queue saved before the time was kept counts as old.
      hidden:
          playedAt == null ||
          (now ?? DateTime.now()).difference(playedAt) > staleAfter,
      tracks: List.unmodifiable(found.tracks),
      entryKeys: List.unmodifiable(keys),
      index: index,
      resumeAt: keptCurrent ? saved.position : null,
      shuffle: saved.shuffle,
      repeat: saved.repeat,
    );
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(saveDelay, () => unawaited(save()));
  }

  /// Writes the queue to `queue_state` now.
  Future<void> save() async {
    _saveTimer?.cancel();
    if (!ref.mounted) return;
    final music = state;
    final position =
        music.resumeAt ?? (music.loaded ? _position : Duration.zero);
    _savedPosition = position;
    // Songs opened from outside the library aren't in the database, so
    // only the library's songs are kept for the next launch.
    final kept = [
      for (final t in music.tracks)
        if (!t.isLoose) t.id,
    ];
    final before = music.index < 0
        ? 0
        : music.tracks.take(music.index).where((t) => !t.isLoose).length;
    final currentKept = music.current != null && !music.current!.isLoose;
    try {
      await _store.save(
        QueueSnapshot(
          trackIds: kept,
          index: kept.isEmpty ? 0 : before.clamp(0, kept.length - 1),
          position: currentKept ? position : Duration.zero,
          shuffle: music.shuffle,
          repeat: music.repeat,
          playedAt: _playedAt,
        ),
      );
    } on Object {
      // Best effort: the queue still plays.
    }
  }

  // --------------------------------------------------------- the player

  Future<void> _open(int index) async {
    final settings = await _settings();
    if (settings != null) await _applyOptions(settings);
    await _service.setRepeat(state.repeat);
    if (!ref.mounted) return;
    _wake();
    // Loaded only now: until openMusic switches the player to music, its
    // updates are still the video's.
    state = state.copyWith(loaded: true, playing: false);
    await _player.openMusic([
      for (final track in state.tracks) track.path,
    ], index: index);
  }

  /// Shows a hidden queue again: music plays or the queue changes.
  void _wake() {
    _closed = null;
    if (state.hidden) state = state.copyWith(hidden: false);
  }

  Future<AppSettings?> _settings() async {
    try {
      return await ref.read(appSettingsControllerProvider.future);
    } on Object {
      return null;
    }
  }

  Future<void> _applyOptions(AppSettings settings) => _service.setMusicOptions(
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
        resumeAt: () => state.resumeAt ?? _position,
      );
      _scheduleSave();
      return;
    }
    if (next.media == null) return;

    // The player moved to another entry: the next song, or a jump. A
    // queue edit moves the playing entry too, but the queue already knows.
    final moved =
        previous == null ||
        previous.playlistIndex != next.playlistIndex ||
        previous.media != next.media;
    final at = next.playlistIndex;
    if (moved && at >= 0 && at < state.tracks.length && at != state.index) {
      _counted = false;
      _position = Duration.zero;
      _seekOnLoad = null;
      state = state.copyWith(index: at, resumeAt: () => null);
      _scheduleSave();
    }
    if (next.playing) _playedAt = DateTime.now();
    if (next.playing != state.playing) {
      state = state.copyWith(playing: next.playing);
      if (!next.playing) _scheduleSave();
    }
    _position = next.position;
    if (next.playing &&
        (_position - _savedPosition).abs() >= savePositionEvery) {
      _savedPosition = _position;
      _scheduleSave();
    }

    final seek = _seekOnLoad;
    if (seek != null && next.isLoaded) {
      _seekOnLoad = null;
      unawaited(_player.seek(seek));
      return;
    }
    // Back where the music stopped: the player's position counts again.
    final waitedAt = state.resumeAt;
    if (seek == null &&
        waitedAt != null &&
        (next.position - waitedAt).abs() <= const Duration(seconds: 2)) {
      state = state.copyWith(resumeAt: () => null);
    }
    _maybeCount(next);
  }

  void _maybeCount(PlayerState player) {
    final track = state.current;
    if (_counted || track == null || track.isLoose || !player.isLoaded) {
      return;
    }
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

/// [items] sorted by [rank], equal ranks keeping their order.
List<T> sortedStable<T>(List<T> items, int Function(T) rank) {
  final indexed = [for (var i = 0; i < items.length; i++) (i, items[i])]
    ..sort((a, b) {
      final r = rank(a.$2).compareTo(rank(b.$2));
      return r != 0 ? r : a.$1.compareTo(b.$1);
    });
  return [for (final (_, item) in indexed) item];
}
