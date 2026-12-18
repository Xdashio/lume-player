import 'dart:async';
import 'dart:math' as math;

import 'package:lume/core/media_files.dart';
import 'package:lume/core/perf_timer.dart';
import 'package:lume/services/audio_output.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';
import 'package:lume/services/video_colors.dart';
import 'package:media_kit/media_kit.dart' show Playlist, Track, Tracks;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_controller.g.dart';

/// Position and buffer reach the UI at most 4 times a second (docs/02).
const positionThrottle = Duration(milliseconds: 250);

/// Lowest and highest playback rate (docs/04 — Speed).
const minRate = 0.1;
const maxRate = 4.0;

/// Speeds the `[` and `]` keys step through (docs/08).
const speedSteps = [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 1.75, 2.0, 3.0, 4.0];

/// Volume change for ↑/↓ and the mouse wheel, in percent (docs/08).
const volumeStep = 5.0;

/// Highest volume the keys, wheel and volume slider reach. Louder than
/// that is the Playback page's volume boost.
const maxVolume = 100.0;

/// Audio delay range on the Audio page, in ms (docs/04 — Audio delay).
const maxAudioDelayMs = 5000;

/// Volume boost range in percent (docs/04 — Volume boost).
const minVolumeBoost = 100.0;
const maxVolumeBoost = 600.0;

/// mpv `volume` for a user volume (0–100) and a boost (100–600%).
///
/// mpv's softvol is cubic (gain = (volume/100)³, docs/04), so mpv volume
/// 600 would be 216× louder. The cube root keeps the boost linear: 300%
/// boost is 3× the loudness of the same volume without boost.
double mpvVolume(double volume, double boost) =>
    volume * math.pow(boost / 100, 1 / 3).toDouble();

/// User volume (0–100) from an mpv `volume` reading and the boost.
double userVolume(double mpv, double boost) =>
    (mpv / math.pow(boost / 100, 1 / 3)).clamp(0.0, maxVolume);

/// How long an error before the first frame may wait for the file to
/// start anyway before Lume says it can't be played (P8-06).
const openFailGrace = Duration(milliseconds: 1500);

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

  /// Waits before calling an open failed: mpv reports some errors (no
  /// sound device, a bad frame) on files that then play fine.
  Timer? _failTimer;

  PlayerService get _service => ref.read(playerServiceProvider);

  @override
  PlayerState build() {
    final service = ref.watch(playerServiceProvider);
    final subscription = service.events.listen(_onEvent);
    ref.onDispose(() {
      _failTimer?.cancel();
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
      duration: (v) {
        // It plays after all: whatever mpv said before doesn't stop it.
        if (v > Duration.zero) _failTimer?.cancel();
        state = state.copyWith(
          duration: v,
          error: v > Duration.zero ? null : state.error,
        );
      },
      playing: (v) => state = state.copyWith(playing: v),
      completed: () => state = state.copyWith(playing: false),
      tracks: (v) => state = state.copyWith(tracks: v),
      track: _onTrack,
      volume: (v) =>
          state = state.copyWith(volume: userVolume(v, state.volumeBoost)),
      rate: (v) => state = state.copyWith(speed: v),
      size: _onSize,
      error: _onError,
      playlist: _onPlaylist,
      subDelay: (v) => state = state.copyWith(subDelay: v),
    );
  }

  /// Times each video open to its first frame (docs/01: under 500 ms).
  final _openTimer = OpenTimer();

  void _onSize(int w, int h) {
    state = state.copyWith(width: w, height: h);
    if (w <= 0 || h <= 0) return;
    final ms = _openTimer.finish();
    if (ms != null) {
      unawaited(
        ref.read(loggingServiceProvider).info('open', 'first frame $ms ms'),
      );
    }
  }

  /// mpv's errors go to the log. One that comes before the file has
  /// started, and isn't followed by its length within [openFailGrace],
  /// means the file can't be played (P8-06): [PlayerState.openFailed].
  void _onError(Object error) {
    unawaited(ref.read(loggingServiceProvider).warning('player', '$error'));
    if (state.isLoaded) return;
    _failTimer?.cancel();
    _failTimer = Timer(openFailGrace, () {
      if (ref.mounted && !state.isLoaded) {
        state = state.copyWith(error: error);
      }
    });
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
        ? localPath(medias[index].uri)
        : null;
    if (media == state.media) {
      if (index != state.playlistIndex ||
          medias.length != state.playlistLength) {
        state = state.copyWith(
          playlistIndex: index,
          playlistLength: medias.length,
        );
      }
      return;
    }
    // A new file: drop the old one's times and tracks so nothing reads them
    // as the new file's. mpv sends the new ones once the file loads.
    _pendingPosition = null;
    state = state.copyWith(
      media: media,
      playlistIndex: index,
      playlistLength: medias.length,
      position: Duration.zero,
      duration: Duration.zero,
      buffered: 0,
      tracks: const Tracks(),
      selectedAudioId: null,
      selectedSubtitleId: null,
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
  Future<void> open(List<String> paths) =>
      _open(paths, mode: PlaybackMode.video);

  /// Opens [paths] as music (docs/02 — One player, two modes) and plays
  /// the one at [index]: no picture, and mpv's playlist plays them back to
  /// back with the next file loaded ahead (gapless, docs/04).
  Future<void> openMusic(List<String> paths, {int index = 0}) =>
      _open(paths, mode: PlaybackMode.music, index: index);

  Future<void> _open(
    List<String> paths, {
    required PlaybackMode mode,
    int index = 0,
  }) async {
    if (paths.isEmpty) return;
    // Start clean, so reopening the file already loaded still reads as a
    // new open (resume, history).
    _pendingPosition = null;
    _failTimer?.cancel();
    final switching = mode != state.mode;
    state = state.copyWith(
      error: null,
      media: null,
      playlistIndex: -1,
      mode: mode,
      position: Duration.zero,
      duration: Duration.zero,
      buffered: 0,
    );
    // mpv keeps `vid` for the files after, so it changes only with the
    // mode. The picture starts on (the video output attaches at start).
    if (switching) {
      await _service.setVideoOutput(on: mode == PlaybackMode.video);
      // The queue's repeat is for music; a video plays once.
      if (mode == PlaybackMode.video) await _service.setRepeat(QueueRepeat.off);
    }
    if (mode == PlaybackMode.video) await _applyVideoDefaults();
    if (mode == PlaybackMode.video) {
      _openTimer.begin();
    } else {
      _openTimer.cancel();
    }
    await _service.open(paths, index: index);
  }

  /// Stops the video and unloads it, for leaving the player (Back). It
  /// pauses first, so the watch history saves where it was; music is left
  /// alone, since its queue waits to resume on its own.
  Future<void> stopVideo() async {
    if (state.mode != PlaybackMode.video || state.media == null) return;
    await _service.pause();
    await _service.stop();
  }

  /// A video starts at the default speed (`player.defaultSpeed`). The
  /// first one also shows or hides subtitles as Settings say
  /// (`subs.enabled`); after that C and the Settings switch decide, so a
  /// choice made while watching carries on to the next video. Settings
  /// load at startup; until they have, nothing changes and open isn't held
  /// up.
  Future<void> _applyVideoDefaults() async {
    final settings = ref.read(appSettingsControllerProvider).value;
    final first = !_subsDefaultApplied;
    _subsDefaultApplied = true;
    if (settings == null) return;
    if (first) state = state.copyWith(subtitlesVisible: settings.subsEnabled);
    if (state.speed != settings.defaultSpeed) {
      await setRate(settings.defaultSpeed);
    }
  }

  bool _subsDefaultApplied = false;

  /// Pauses whatever plays.
  Future<void> pause() => _service.pause();

  /// Plays from where it is.
  Future<void> play() => _service.play();

  /// Loads the subtitle file at [path] on top of the current video
  /// (docs/07 — Upload subtitle file, drop a subtitle onto the video).
  /// With [select] it is shown now and subtitles turn on; otherwise it is
  /// only added to the list (restoring a file loaded earlier).
  Future<void> addSubtitle(String path, {bool select = true}) async {
    await _service.addSubtitleFile(path, select: select);
    if (!select) return;
    // media_kit doesn't report a track picked by `sub-add`, so ask mpv.
    final id = await _service.currentSubtitleTrack();
    if (!ref.mounted || id == null) return;
    state = state.copyWith(
      selectedSubtitleId: id.toString(),
      subtitlesVisible: true,
    );
  }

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

  /// Sets volume 0–100. mpv gets it with the boost applied.
  Future<void> setVolume(double volume) async {
    final value = volume.clamp(0.0, maxVolume);
    state = state.copyWith(volume: value);
    await _service.setVolume(mpvVolume(value, state.volumeBoost));
  }

  /// Sets volume boost, [minVolumeBoost]–[maxVolumeBoost] percent.
  Future<void> setVolumeBoost(double boost) async {
    final value = boost.clamp(minVolumeBoost, maxVolumeBoost).roundToDouble();
    state = state.copyWith(volumeBoost: value);
    await _service.setVolume(mpvVolume(state.volume, value));
  }

  /// Sets how the picture fits the window. The video widget does the
  /// fitting (Original = contain, Fill = cover, Stretch = fill): mpv's
  /// `panscan`/`keepaspect` act inside media_kit's frame, which already has
  /// the video's own shape, so they change nothing on screen.
  void setZoom(ZoomMode mode) => state = state.copyWith(zoom: mode);

  /// Sets the Modify colors values; each is clamped to its range.
  Future<void> setColors(VideoColors colors) async {
    final value = const VideoColors().copyWith(
      brightness: colors.brightness,
      contrast: colors.contrast,
      saturation: colors.saturation,
      hue: colors.hue,
    );
    if (value == state.colors) return;
    state = state.copyWith(colors: value);
    await _service.setColors(value);
  }

  /// Puts all four colors back to their defaults ("Reset all").
  Future<void> resetColors() => setColors(const VideoColors());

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

  /// Seeks one seek step (settings, 10s by default) forward (+1) or back
  /// (-1). Returns the step in seconds.
  Future<int> seekStep(int direction) async {
    final step = await _seekStepSeconds();
    await seekRelative(step * direction.sign);
    return step;
  }

  /// Jumps to [fraction] (0.0–1.0) of the video: the 0–9 keys.
  Future<void> seekToFraction(double fraction) async {
    if (!state.isLoaded) return;
    final ms = state.duration.inMilliseconds * fraction.clamp(0.0, 1.0);
    await seek(Duration(milliseconds: ms.round()));
  }

  /// Changes volume by [delta] percent, within 0–[maxVolume].
  /// Turning it up while muted unmutes, like an OS mixer.
  Future<void> changeVolume(double delta) async {
    if (delta > 0 && state.muted) await toggleMute();
    await setVolume((state.volume + delta).clamp(0.0, maxVolume));
  }

  /// Moves one step up (+1) or down (-1) through [speedSteps].
  Future<void> stepSpeed(int direction) async {
    final current = state.speed;
    const epsilon = 0.001;
    final next = direction > 0
        ? speedSteps.firstWhere(
            (s) => s > current + epsilon,
            orElse: () => speedSteps.last,
          )
        : speedSteps.lastWhere(
            (s) => s < current - epsilon,
            orElse: () => speedSteps.first,
          );
    await setRate(next);
  }

  /// Back to normal speed (Backspace).
  Future<void> resetSpeed() => setRate(1);

  /// Steps one frame forward or back. Only while paused (docs/08).
  Future<void> frameStep({required bool forward}) async {
    if (state.playing || !state.isLoaded) return;
    await (forward ? _service.frameStep() : _service.frameBackStep());
  }

  /// Shifts subtitles by [delta] seconds (Z/X keys, the Sync page's
  /// buttons). Positive shows them later. Rounded to 0.1s so repeated
  /// presses don't drift.
  Future<void> nudgeSubtitleDelay(double delta) =>
      setSubtitleDelay(((state.subDelay + delta) * 10).round() / 10);

  /// Sets the subtitle offset to [seconds] (mpv `sub-delay`), to the ms.
  /// mpv's own report of `sub-delay` comes back as the same value.
  Future<void> setSubtitleDelay(double seconds) async {
    final value = (seconds * 1000).round() / 1000;
    state = state.copyWith(subDelay: value);
    await _service.setSubtitleDelay(value);
  }

  /// Line heard now (Sync page, UX-12): the line on screen, or else the
  /// next one, starts at the playback position.
  Future<void> lineHeardNow() async {
    final delay = await _service.lineHeardNow();
    if (delay != null) {
      state = state.copyWith(subDelay: (delay * 1000).round() / 1000);
    }
  }

  /// Shows or hides subtitles (C key, Enable subtitles). Keeps the
  /// selected track: Lume draws subtitles itself from mpv's `sub-text`, so
  /// this hides that layer and leaves mpv's `sub-visibility` at `no`.
  void toggleSubtitles() {
    _subsDefaultApplied = true;
    state = state.copyWith(subtitlesVisible: !state.subtitlesVisible);
  }

  /// Shows or hides subtitles (Settings → Show subtitles).
  void setSubtitlesVisible({required bool visible}) {
    _subsDefaultApplied = true;
    state = state.copyWith(subtitlesVisible: visible);
  }

  /// Shows subtitle track [id], or none for null (the Subtitles page).
  /// Picking on the page also turns subtitles on; a restored choice
  /// ([show] false) leaves them as they are.
  Future<void> selectSubtitleTrack(int? id, {bool show = true}) async {
    state = state.copyWith(
      selectedSubtitleId: id?.toString() ?? 'no',
      subtitlesVisible: show || state.subtitlesVisible,
    );
    await _service.setSubtitleTrack(id);
  }

  /// Moves to the next subtitle track, then to none, then round again
  /// (V key). Returns the track now shown, or null for none.
  Future<SubtitleChoice> cycleSubtitleTrack() async {
    final ids = _trackIds(state.tracks.subtitle.map((t) => t.id));
    if (ids.isEmpty) return const SubtitleChoice.none();
    final current = int.tryParse(state.selectedSubtitleId ?? '');
    final index = current == null ? -1 : ids.indexOf(current);
    final next = index + 1 < ids.length ? ids[index + 1] : null;
    state = state.copyWith(
      selectedSubtitleId: next?.toString() ?? 'no',
      subtitlesVisible: true,
    );
    await _service.setSubtitleTrack(next);
    return next == null
        ? const SubtitleChoice.off()
        : SubtitleChoice.track(next, _subtitleName(next));
  }

  /// Moves to the next audio track, round again after the last (B key).
  /// Returns the track now playing, or null when there is only one or none.
  Future<({int id, String? name})?> cycleAudioTrack() async {
    final ids = _trackIds(state.tracks.audio.map((t) => t.id));
    if (ids.length < 2) return null;
    final current = int.tryParse(state.selectedAudioId ?? '');
    final index = current == null ? -1 : ids.indexOf(current);
    final next = ids[(index + 1) % ids.length];
    state = state.copyWith(selectedAudioId: next.toString());
    await _service.setAudioTrack(next);
    return (id: next, name: _audioName(next));
  }

  /// Plays audio track [id] (Audio page).
  Future<void> selectAudioTrack(int id) async {
    state = state.copyWith(selectedAudioId: id.toString());
    await _service.setAudioTrack(id);
  }

  /// Sets this video's audio delay in ms, clamped to ±[maxAudioDelayMs].
  Future<void> setAudioDelay(int ms) async {
    final value = _clampDelay(ms);
    if (value == state.audioDelayMs) return;
    state = state.copyWith(audioDelayMs: value);
    await _applyAudioDelay();
  }

  /// Moves this video's audio delay by [deltaMs].
  Future<void> nudgeAudioDelay(int deltaMs) =>
      setAudioDelay(state.audioDelayMs + deltaMs);

  /// The sound now plays on [output], whose saved delay is [delayMs].
  Future<void> setAudioOutput(AudioOutput output, int delayMs) async {
    final value = _clampDelay(delayMs);
    if (output == state.audioOutput && value == state.outputDelayMs) return;
    final changed = value != state.outputDelayMs;
    state = state.copyWith(audioOutput: output, outputDelayMs: value);
    if (changed) await _applyAudioDelay();
  }

  /// Sets the delay for the current output in ms.
  Future<void> setOutputDelay(int ms) async {
    final value = _clampDelay(ms);
    if (value == state.outputDelayMs) return;
    state = state.copyWith(outputDelayMs: value);
    await _applyAudioDelay();
  }

  static int _clampDelay(int ms) => ms.clamp(-maxAudioDelayMs, maxAudioDelayMs);

  /// mpv gets the output's delay plus this video's, on top of the
  /// pipeline offset (see [PlayerService.setAudioDelay]).
  Future<void> _applyAudioDelay() =>
      _service.setAudioDelay(state.outputDelayMs + state.audioDelayMs);

  /// Next / previous entry in the opened files (N / Shift+N).
  Future<void> next() => _service.next();
  Future<void> previous() => _service.previous();

  Future<int> _seekStepSeconds() async {
    try {
      final settings = await ref.read(appSettingsControllerProvider.future);
      return settings.seekStepS;
    } on Object {
      return const AppSettings().seekStepS;
    }
  }

  /// Real track ids in order; mpv's "auto" and "no" entries are left out.
  List<int> _trackIds(Iterable<String> ids) => [
    for (final id in ids)
      if (int.tryParse(id) case final int value) value,
  ];

  String? _subtitleName(int id) {
    final track = state.tracks.subtitle
        .where((t) => t.id == id.toString())
        .firstOrNull;
    return _name(track?.title, track?.language);
  }

  String? _audioName(int id) {
    final track = state.tracks.audio
        .where((t) => t.id == id.toString())
        .firstOrNull;
    return _name(track?.title, track?.language);
  }

  String? _name(String? title, String? language) {
    for (final value in [title, language]) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return null;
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

/// What the V key switched to.
sealed class SubtitleChoice {
  const SubtitleChoice();

  /// The video has no subtitle tracks.
  const factory SubtitleChoice.none() = NoSubtitles;

  /// Subtitles turned off.
  const factory SubtitleChoice.off() = SubtitlesOff;

  /// Track [id] is shown; [name] is its title or language, if it has one.
  const factory SubtitleChoice.track(int id, String? name) =
      SubtitleTrackChoice;
}

final class NoSubtitles extends SubtitleChoice {
  const NoSubtitles();
}

final class SubtitlesOff extends SubtitleChoice {
  const SubtitlesOff();
}

final class SubtitleTrackChoice extends SubtitleChoice {
  const SubtitleTrackChoice(this.id, this.name);
  final int id;
  final String? name;
}
