import 'dart:async';
import 'dart:io';

import 'package:lume/core/languages.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/settings_service.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:path/path.dart' as p;

/// Real engine backed by media_kit (libmpv) — applies init options from docs/04.
class MediaKitEngine implements PlayerEngine {
  MediaKitEngine({required this.configuration, required this.settings}) {
    _initPlayer();
    _hookEvents();
    _applyInitOptions();
  }

  final PlayerConfiguration configuration;
  final AppSettings settings;

  late final Player _player;
  late final NativePlayer _native;
  late final VideoController _videoController;
  final _eventsController = StreamController<EngineEvent>.broadcast();

  @override
  Stream<EngineEvent> get events => _eventsController.stream;

  /// The underlying media_kit Player for VideoController.
  @override
  Player get player => _player;

  @override
  VideoController get videoController => _videoController;

  void _initPlayer() {
    _player = Player(configuration: configuration);
    _native = _player.platform! as NativePlayer;
    // Attach the video output now, before any open: Player.open waits for
    // it, so even a file passed on the command line gets a picture.
    _videoController = VideoController(_player);
  }

  void _hookEvents() {
    _player.stream.position.listen(
      (v) => _eventsController.add(EngineEvent.position(v)),
    );
    _player.stream.duration.listen(
      (v) => _eventsController.add(EngineEvent.duration(v)),
    );
    // buffer stream emits Duration (buffered ahead),
    // convert to 0.0-1.0 fraction
    _player.stream.buffer.listen((v) {
      final dur = _player.state.duration;
      final frac = dur > Duration.zero
          ? v.inMilliseconds / dur.inMilliseconds
          : 0.0;
      _eventsController.add(EngineEvent.buffer(frac.clamp(0.0, 1.0)));
    });
    _player.stream.playing.listen(
      (v) => _eventsController.add(EngineEvent.playing(v)),
    );
    // media_kit also reports `false` when the next file starts; only the
    // end of a file is a completion.
    _player.stream.completed
        .where((done) => done)
        .listen((_) => _eventsController.add(const EngineEvent.completed()));
    _player.stream.tracks.listen((v) {
      _eventsController.add(EngineEvent.tracks(v));
      unawaited(_resolveAutoTracks(_player.state.track));
    });
    _player.stream.track.listen((v) {
      // Picking one track by hand reports the other as `auto` again.
      if (v.audio.id == 'auto' || v.subtitle.id == 'auto') {
        unawaited(_resolveAutoTracks(v));
      } else {
        _resolveGen++;
        _eventsController.add(EngineEvent.track(v));
      }
    });
    _player.stream.volume.listen(
      (v) => _eventsController.add(EngineEvent.volume(v)),
    );
    _player.stream.rate.listen(
      (v) => _eventsController.add(EngineEvent.rate(v)),
    );
    _player.stream.error.listen(
      (e) => _eventsController.add(EngineEvent.error(e)),
    );
    // mpv fills in the video's size once the first frame is decoded, so
    // this also marks how long an open took (docs/01 — Open file).
    _player.stream.videoParams.listen((v) {
      final (w, h) = (v.dw ?? v.w, v.dh ?? v.h);
      if (w != null && h != null) {
        _eventsController.add(EngineEvent.size(w, h));
      }
    });

    // Playlist events (gapless, next/prev)
    _player.stream.playlist.listen((v) {
      // During a queue edit media_kit reports the new list with the old
      // index for a moment; [_edit] sends the right one when it's done.
      if (_editing > 0) return;
      _eventsController.add(EngineEvent.playlist(v));
      final at = v.index;
      unawaited(
        _reportDuration(
          at >= 0 && at < v.medias.length ? v.medias[at].uri : null,
        ),
      );
    });

    // media_kit has no sub-delay stream: observe mpv's property, so the
    // Sync page, Z/X and a restored offset all show the same value
    // whichever set it. mpv sends it as a string ("0.000000").
    unawaited(
      _native.observeProperty('sub-delay', (v) async {
        if (!_eventsController.isClosed) {
          _eventsController.add(EngineEvent.subDelay(double.tryParse(v) ?? 0));
        }
      }),
    );
  }

  /// media_kit reports `auto` until a track is picked by hand, so the UI
  /// can't name what mpv chose. Read mpv's `aid`/`sid` (the real ids once
  /// the file is loaded) and report those instead. Right after the track
  /// list arrives mpv may not have chosen yet, so ask again a few times.
  Future<void> _resolveAutoTracks(Track now) async {
    if (now.audio.id != 'auto' && now.subtitle.id != 'auto') return;
    final gen = ++_resolveGen;
    var resolved = now;
    for (var attempt = 0; attempt < _resolveAttempts; attempt++) {
      if (attempt > 0) await Future<void>.delayed(_resolveRetry);
      if (_eventsController.isClosed || gen != _resolveGen) return;
      final aid = (await _native.getProperty('aid')).trim();
      final sid = (await _native.getProperty('sid')).trim();
      if (_eventsController.isClosed || gen != _resolveGen) return;
      resolved = now.copyWith(
        audio: now.audio.id == 'auto' && _chosen(aid)
            ? AudioTrack(aid, null, null)
            : now.audio,
        subtitle: now.subtitle.id == 'auto' && _chosen(sid)
            ? SubtitleTrack(sid, null, null)
            : now.subtitle,
      );
      if (!_waitingForMpv(resolved)) break;
    }
    _eventsController.add(EngineEvent.track(resolved));
  }

  /// Sends the length of the file now playing, after the playlist event.
  ///
  /// The controller clears the length when the player moves to the next
  /// file, but mpv reports a new length only when it differs: the next of
  /// two songs as long as each other (an album of equal tracks, episodes)
  /// would never count as loaded. So read mpv's `duration` once the file
  /// has loaded (it is empty until then) and send it again.
  ///
  /// Right after an open, mpv still holds the file before (a video the
  /// music replaces): its `path` and `duration` are that file's until the
  /// new one loads. A length read then would make the new file count as
  /// loaded too early, and a seek sent on it (resume) would be lost. So
  /// the length counts only once mpv's `path` is [uri]. If the two never
  /// match (a path written another way), the last tries send the length
  /// anyway: late is better than never.
  Future<void> _reportDuration(String? uri) async {
    final gen = ++_durationGen;
    for (var attempt = 0; attempt < _durationAttempts; attempt++) {
      if (attempt > 0) await Future<void>.delayed(_resolveRetry);
      if (_eventsController.isClosed || gen != _durationGen) return;
      if (uri != null && attempt < _durationAttempts - _resolveAttempts) {
        final path = (await _native.getProperty('path')).trim();
        if (_eventsController.isClosed || gen != _durationGen) return;
        if (!samePath(path, uri)) continue;
      }
      final seconds = double.tryParse(
        (await _native.getProperty('duration')).trim(),
      );
      if (_eventsController.isClosed || gen != _durationGen) return;
      if (seconds != null && seconds > 0) {
        _eventsController.add(
          EngineEvent.duration(Duration(microseconds: (seconds * 1e6).round())),
        );
        return;
      }
    }
  }

  int _durationGen = 0;
  int _resolveGen = 0;
  static const _resolveAttempts = 20;
  static const _durationAttempts = 50;
  static const _resolveRetry = Duration(milliseconds: 100);

  static bool _chosen(String id) => id.isNotEmpty && id != 'auto';

  /// Still `auto` for a kind of track the file has, so mpv hasn't chosen.
  bool _waitingForMpv(Track t) {
    final tracks = _player.state.tracks;
    bool has(Iterable<String> ids) =>
        ids.any((id) => id != 'auto' && id != 'no');
    return (t.audio.id == 'auto' && has(tracks.audio.map((a) => a.id))) ||
        (t.subtitle.id == 'auto' && has(tracks.subtitle.map((s) => s.id)));
  }

  void _applyInitOptions() {
    for (final MapEntry(:key, :value) in initOptions(settings).entries) {
      _native.setProperty(key, value);
    }
  }

  @override
  Future<void> open(List<String> paths, {int index = 0}) async {
    final media = paths.map(Media.new).toList();
    // Start at [index] directly: opening at 0 and jumping would start the
    // first file for a moment.
    await _player.open(Playlist(media, index: index));
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> add(String path) => _edit(() => _player.add(Media(path)));

  @override
  Future<void> move(int from, int to) =>
      _edit(() => _player.move(from, mpvMoveTarget(from, to)));

  @override
  Future<void> remove(int index) => _edit(() => _player.remove(index));

  @override
  Future<void> jump(int index) => _player.jump(index);

  @override
  Future<void> setRepeat(QueueRepeat mode) =>
      _player.setPlaylistMode(switch (mode) {
        QueueRepeat.off => PlaylistMode.none,
        QueueRepeat.all => PlaylistMode.loop,
        QueueRepeat.one => PlaylistMode.single,
      });

  int _editing = 0;

  /// Runs a queue edit and then reports the playlist once, with the index
  /// mpv plays now: media_kit moves its list at once but the index only
  /// when mpv says so, and in between the playing entry looks like another
  /// song (docs/04 — never reopen the playlist while playing).
  Future<void> _edit(Future<void> Function() change) async {
    _editing++;
    try {
      await change();
    } finally {
      _editing--;
    }
    if (_editing > 0 || _eventsController.isClosed) return;
    final pos = int.tryParse(
      (await _native.getProperty('playlist-pos')).trim(),
    );
    if (_eventsController.isClosed) return;
    final medias = _player.state.playlist.medias;
    _eventsController.add(
      EngineEvent.playlist(Playlist(medias, index: pos ?? -1)),
    );
  }

  @override
  Future<String> getProperty(String name) => _native.getProperty(name);

  @override
  Future<void> setProperty(String name, String value) async {
    await _native.setProperty(name, value);
  }

  @override
  Future<void> command(List<String> args) async {
    await _native.command(args);
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> setRate(double rate) => _player.setRate(rate);

  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume);

  @override
  Future<void> setAudioTrack(int? trackId) async {
    if (trackId == null) {
      await _player.setAudioTrack(AudioTrack.no());
    } else {
      await _player.setAudioTrack(AudioTrack(trackId.toString(), null, null));
    }
  }

  @override
  Future<void> setSubtitleTrack(int? trackId) async {
    if (trackId == null) {
      await _player.setSubtitleTrack(SubtitleTrack.no());
    } else {
      await _player.setSubtitleTrack(
        SubtitleTrack(trackId.toString(), null, null),
      );
    }
  }

  @override
  Future<void> dispose() async {
    await _player.dispose();
    await _eventsController.close();
  }
}

/// Whether mpv's `path` and a playlist entry's URI name the same file:
/// one may be a `file://` URI and the other a plain path, and on Windows
/// the slashes and letter case may differ.
bool samePath(String a, String b, {bool? windows}) {
  final win = windows ?? Platform.isWindows;
  return _plainPath(a, win) == _plainPath(b, win);
}

String _plainPath(String path, bool windows) {
  if (path.isEmpty) return path;
  final context = windows ? p.windows : p.posix;
  var plain = path;
  if (path.startsWith('file://')) {
    try {
      plain = Uri.parse(path).toFilePath(windows: windows);
    } on Object {
      return path;
    }
  } else if (path.contains('://')) {
    return path; // A stream URL: compared as written.
  }
  plain = context.normalize(plain);
  return windows ? plain.toLowerCase() : plain;
}

/// mpv's `playlist-move` puts the entry in front of the one now at its
/// second argument. Moving down, that is one past where it should end up.
int mpvMoveTarget(int from, int to) => from < to ? to + 1 : to;

/// mpv options set once when the engine starts (docs/04 - Init options).
Map<String, String> initOptions(AppSettings settings) {
  final slang = mpvLanguageList(settings.subsPreferredLangs);
  final alang = mpvLanguageList(settings.audioPreferredLangs);
  return {
    'hwdec': settings.hwdec,
    // The output the person picked in Settings → Audio & music; `auto`
    // follows the system's default.
    'audio-device': settings.audioDevice,
    'keep-open': 'yes',
    'volume-max': settings.volumeMax.toString(),
    'gapless-audio': settings.musicGapless ? 'weak' : 'no',
    'prefetch-playlist': 'yes',
    'replaygain': settings.musicReplayGain,
    // Sidecar subtitles next to the video (same name, any language tag).
    'sub-auto': settings.subsAutoLoadSidecar ? 'fuzzy' : 'no',
    // Styled ASS keeps its look when mpv draws it (P3-04). media_kit turns
    // this off, and changing it while a file plays drops the subtitles.
    // Lume's own overlay reads plain `sub-text`, which this doesn't change.
    'sub-ass': 'yes',
    // media_kit draws each frame on the UI thread, and libmpv's render call
    // waits there until the frame's display time (by default 50 ms ahead).
    // That froze the window between frames and halved the frame rate
    // (11.5 of 24 fps); drawing when the frame is due keeps the full rate.
    'video-timing-offset': '0',
    // The picture reaches the screen through Flutter after mpv hands it
    // over; hold sound back by the same time (see [pipelineAudioDelay]).
    // Subtitles are drawn by Flutter on the same frame as the picture, so
    // they need no shift. The Audio page's own delay (P2-05) adds to this.
    'audio-delay': '$pipelineAudioDelay',
    // media_kit keeps 32 MB of what was already played for seeking back;
    // local files reread fast, so 8 MB is plenty and a long film stays
    // smaller in memory (docs/01 — Memory, P8-05).
    'demuxer-max-back-bytes': '${8 * 1024 * 1024}',
    if (slang.isNotEmpty) 'slang': slang,
    if (alang.isNotEmpty) 'alang': alang,
  };
}
