import 'dart:async';
import 'dart:io';

import 'package:lume/core/result.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';
import 'package:lume/services/video_thumbnails.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'watch_session.g.dart';

/// Played time between two position saves (docs/04 — Resume logic).
const positionSaveInterval = Duration(seconds: 5);

/// Share of the duration from which Home's thumbnail is taken (docs/07),
/// once playback has run steadily for [thumbnailSteady] (V-02).
const thumbnailRatio = 0.10;

/// The saved subtitle choice for "off" (`media_prefs.sub_track`).
const noSubtitleTrack = 'no';

/// Starts a saved subtitle choice that is a file the user loaded
/// (`file:/path/movie.srt`), since its track id changes between plays.
const subtitleFilePrefix = 'file:';

/// An offer to resume `path` at `position`, shown as a toast.
typedef ResumeOffer = ({String path, Duration position});

/// Watches what plays and keeps its history (docs/04 — Resume logic).
///
/// For each opened video: registers it by media key, offers or applies the
/// saved position per `player.resume`, saves the position every 5s of
/// playback, on pause, on a new file and on close, and takes Home's
/// thumbnail past 10%, 3s after playback last jumped, retaking a dark or
/// flat frame (V-02). The state is the pending resume offer, if any.
@Riverpod(keepAlive: true)
class WatchSession extends _$WatchSession {
  _Session? _session;

  /// How the next open of a path starts, chosen from a video's menu
  /// (V-05). Used once, by the next video to open.
  ({String path, bool fromStart})? _next;

  @override
  ResumeOffer? build() {
    ref.listen<PlayerState>(
      playerControllerProvider,
      _onPlayer,
      fireImmediately: true,
    );
    return null;
  }

  /// Seeks to the offered position (toast "Resume", or the toast timing out).
  Future<void> resume() async {
    final offer = state;
    if (offer == null) return;
    state = null;
    final session = _session;
    if (session?.path != offer.path) return;
    await ref.read(playerControllerProvider.notifier).seek(offer.position);
    session?.settled = true;
  }

  /// Keeps playing from the start (toast "Start over").
  void startOver() {
    final offer = state;
    state = null;
    final session = _session;
    if (session != null && session.path == offer?.path) session.settled = true;
  }

  /// Makes the next open of [path] resume where it stopped, or start
  /// from the beginning when [fromStart], whatever `player.resume` says
  /// (the Resume and Play from the start menu items, V-05).
  void startNext(String path, {required bool fromStart}) {
    _next = (path: path, fromStart: fromStart);
  }

  /// Remembers the audio track and delay now playing for this file
  /// (`media_prefs`), so they come back when it is opened again. Called
  /// after the person picks them: the Audio page and the B key.
  Future<void> rememberAudio() async {
    final session = _session;
    final key = session?.key;
    if (session == null || key == null) return;
    final player = ref.read(playerControllerProvider);
    final track = int.tryParse(player.selectedAudioId ?? '');
    // A choice made now wins over one still waiting to be restored.
    session.audioRestored = true;
    await ref
        .read(mediaHistoryServiceProvider)
        .saveAudioPrefs(
          key,
          audioTrack: track,
          audioDelayMs: player.audioDelayMs,
        );
  }

  /// Remembers the subtitle track now selected for this file (`media_prefs`,
  /// a track id or `no` for off), so it comes back when the file is opened
  /// again. Called after the Subtitles page and the V key.
  Future<void> rememberSubtitles() async {
    final session = _session;
    if (session == null) return;
    final player = ref.read(playerControllerProvider);
    final id = player.selectedSubtitleId;
    final track = player.tracks.subtitle.where((t) => t.id == id).firstOrNull;
    final file = track == null ? null : _loadedFileOf(session, track.title);
    await _saveSubtitleChoice(
      session,
      file != null
          ? '$subtitleFilePrefix$file'
          : int.tryParse(id ?? '')?.toString() ?? noSubtitleTrack,
    );
  }

  /// Remembers the subtitle offset now set for this file (`media_prefs`
  /// `sub_delay_ms`), so it comes back when the file is opened again.
  /// Called after the Sync page and Z/X.
  Future<void> rememberSubtitleDelay() async {
    final session = _session;
    final key = session?.key;
    if (session == null || key == null) return;
    // A change made now wins over one still waiting to be restored.
    session.subDelayRestored = true;
    final ms = (ref.read(playerControllerProvider).subDelay * 1000).round();
    await ref
        .read(mediaHistoryServiceProvider)
        .saveSubtitleDelay(key, subDelayMs: ms);
  }

  /// The video playing now and its media key (null until it is known).
  ({String path, String? key})? get current => switch (_session) {
    final session? => (path: session.path, key: session.key),
    null => null,
  };

  /// Loads the subtitle file at [path] onto the video playing and shows it
  /// (Upload subtitle file, a subtitle dropped on the video, or one
  /// downloaded online with [source] `opensubtitles`). The file is
  /// remembered for this video (`external_subtitles`) and loaded again,
  /// still selected, when the video is opened again.
  Future<void> addSubtitleFile(
    String path, {
    String source = 'upload',
    String? language,
    int? osFileId,
  }) async {
    await ref.read(playerControllerProvider.notifier).addSubtitle(path);
    final session = _session;
    final key = session?.key;
    if (session == null || key == null) return;
    session.loaded.add(path);
    await ref
        .read(mediaHistoryServiceProvider)
        .addExternalSubtitle(
          key,
          path,
          source: source,
          language: language,
          osFileId: osFileId,
        );
    await _saveSubtitleChoice(session, '$subtitleFilePrefix$path');
  }

  Future<void> _saveSubtitleChoice(_Session session, String value) async {
    final key = session.key;
    if (key == null) return;
    // A choice made now wins over one still waiting to be restored.
    session.subtitlesRestored = true;
    await ref
        .read(mediaHistoryServiceProvider)
        .saveSubtitlePrefs(key, subTrack: value);
  }

  /// The loaded file that mpv titled [title] (it titles a file it loads
  /// with the file's name), if any.
  static String? _loadedFileOf(_Session session, String? title) {
    if (title == null) return null;
    for (final path in session.loaded.toList().reversed) {
      if (p.basename(path) == title) return path;
    }
    return null;
  }

  /// Saves the current file's position now (the app is closing).
  Future<void> flush() async {
    final session = _session;
    if (session != null) await _save(session);
  }

  // ---------------------------------------------------------------- events

  void _onPlayer(PlayerState? previous, PlayerState next) {
    // Music has no resume, thumbnails or per-file prefs; leaving a video for
    // music saves where the video was.
    if (next.mode == PlaybackMode.music) {
      final old = _session;
      _session = null;
      if (old != null) unawaited(_save(old));
      if (state != null) state = null;
      return;
    }
    if (next.media != _session?.path) {
      final old = _session;
      if (old != null) unawaited(_save(old));
      if (state != null) state = null;
      final media = next.media;
      _session = media == null ? null : _Session(media);
      final pick = _next;
      _next = null;
      if (_session case final session? when pick?.path == media) {
        session.fromStart = pick!.fromStart;
      }
      if (_session case final session?) unawaited(_register(session));
      // The audio delay is per file: a new file starts at 0 until its
      // saved delay, if any, is restored.
      if (media != null && next.audioDelayMs != 0) {
        unawaited(ref.read(playerControllerProvider.notifier).setAudioDelay(0));
      }
      // So is the subtitle offset (mpv keeps `sub-delay` across files).
      if (media != null && next.subDelay != 0) {
        unawaited(
          ref.read(playerControllerProvider.notifier).setSubtitleDelay(0),
        );
      }
    }
    final session = _session;
    if (session == null) return;

    // A file that can't play has no place on Recent (P8-06).
    if (next.openFailed) {
      if (!session.failed) {
        session.failed = true;
        unawaited(_forget(session));
      }
      return;
    }

    final wasPlaying = session.playing;
    session
      ..position = next.position
      ..duration = next.duration
      ..playing = next.playing;

    if (wasPlaying && !next.playing) {
      unawaited(_save(session));
    } else if (next.playing &&
        (next.position - session.savedAt).abs() >= positionSaveInterval) {
      unawaited(_save(session));
    }
    unawaited(_decide(session));
    unawaited(_restoreAudio(session, next));
    unawaited(_restoreSubtitleDelay(session));
    unawaited(_restoreSubtitles(session, next));
    unawaited(_restoreFiles(session, next));
    unawaited(_thumbnail(session));
  }

  Future<void> _register(_Session session) async {
    final result = await ref
        .read(mediaHistoryServiceProvider)
        .register(session.path);
    if (!ref.mounted || _session != session) return;
    switch (result) {
      case Success(:final value):
        session
          ..key = value.mediaKey
          ..saved = Duration(milliseconds: value.lastPositionMs);
        if (session.failed) return _forget(session);
        final prefs = await ref
            .read(mediaHistoryServiceProvider)
            .prefs(value.mediaKey);
        if (!ref.mounted || _session != session) return;
        if (prefs case Success(value: final row?)) {
          session
            ..audioTrack = row.audioTrack
            ..audioDelayMs = row.audioDelayMs
            ..subDelayMs = row.subDelayMs
            ..subTrack = row.subTrack;
          if (row.subTrack == null) session.subtitlesRestored = true;
        } else {
          session
            ..audioRestored = true
            ..subtitlesRestored = true
            ..subDelayRestored = true;
        }
        final files = await ref
            .read(mediaHistoryServiceProvider)
            .externalSubtitles(value.mediaKey);
        if (!ref.mounted || _session != session) return;
        if (files case Success(value: final paths)) session.files = paths;
        session.prefsLoaded = true;
        await _decide(session);
        await _restoreAudio(session, ref.read(playerControllerProvider));
        await _restoreSubtitleDelay(session);
        await _restoreSubtitles(session, ref.read(playerControllerProvider));
        await _restoreFiles(session, ref.read(playerControllerProvider));
      case Failure():
        // Not in history: no resume and nothing to save.
        session.decided = true;
    }
  }

  /// Once the key and the duration are known, resumes, offers or skips.
  Future<void> _decide(_Session session) async {
    if (session.decided || session.key == null) return;
    if (session.duration <= Duration.zero) return;
    session.decided = true;
    final point = resumePoint(session.saved, session.duration);
    if (point == null) {
      session.settled = true;
      return;
    }

    final mode = switch (session.fromStart) {
      true => 'never',
      false => 'always',
      null => await _resumeMode(),
    };
    if (!ref.mounted || _session != session) return;
    switch (mode) {
      case 'never':
        session.settled = true;
      case 'always':
        await ref.read(playerControllerProvider.notifier).seek(point);
        session.settled = true;
      default:
        // Settled by the toast: resume() or startOver().
        state = (path: session.path, position: point);
    }
  }

  /// Puts back the saved audio track and delay once the saved prefs are
  /// read and the file's audio tracks are known.
  Future<void> _restoreAudio(_Session session, PlayerState player) async {
    if (session.audioRestored || !session.prefsLoaded) return;
    final track = session.audioTrack;
    final hasTrack =
        track != null &&
        player.tracks.audio.any((t) => t.id == track.toString());
    // Wait for the file's real tracks and mpv's own pick, so that pick
    // can't land after ours and undo it. While a file loads mpv lists only
    // `auto`/`no` and reports `auto`. Only a saved delay needs neither.
    if (track != null &&
        (!player.tracks.audio.any((t) => int.tryParse(t.id) != null) ||
            player.selectedAudioId == null ||
            player.selectedAudioId == 'auto')) {
      return;
    }
    session.audioRestored = true;
    final controller = ref.read(playerControllerProvider.notifier);
    if (hasTrack && player.selectedAudioId != track.toString()) {
      await controller.selectAudioTrack(track);
    }
    if (session.audioDelayMs != 0) {
      await controller.setAudioDelay(session.audioDelayMs);
    }
  }

  /// Puts back the subtitle offset saved for this file once the saved
  /// prefs are read. mpv keeps `sub-delay` across tracks, so it needs no
  /// track list and holds for whichever track is shown.
  Future<void> _restoreSubtitleDelay(_Session session) async {
    if (session.subDelayRestored || !session.prefsLoaded) return;
    session.subDelayRestored = true;
    if (session.subDelayMs == 0) return;
    await ref
        .read(playerControllerProvider.notifier)
        .setSubtitleDelay(session.subDelayMs / 1000);
  }

  /// Puts back the subtitle choice saved for this file, once mpv has
  /// listed the file's subtitle tracks (sidecars included) and made its own
  /// pick from `slang`, so that pick can't land after ours.
  Future<void> _restoreSubtitles(_Session session, PlayerState player) async {
    if (session.subtitlesRestored || !session.prefsLoaded) return;
    final saved = session.subTrack;
    if (saved == null) return;
    final ids = [for (final t in player.tracks.subtitle) ?int.tryParse(t.id)];
    final selected = player.selectedSubtitleId;
    if (ids.isEmpty || selected == null || selected == 'auto') return;
    session.subtitlesRestored = true;
    final controller = ref.read(playerControllerProvider.notifier);
    if (saved == noSubtitleTrack) {
      if (selected != noSubtitleTrack) {
        await controller.selectSubtitleTrack(null, show: false);
      }
      return;
    }
    final id = int.tryParse(saved);
    // A track that is gone (a sidecar moved away) leaves mpv's pick.
    if (id == null || !ids.contains(id) || selected == saved) return;
    await controller.selectSubtitleTrack(id, show: false);
  }

  /// Loads again the subtitle files the user loaded for this video before,
  /// once mpv has loaded the video and made its own pick; the one that was
  /// last chosen is shown. A file that is gone is skipped.
  Future<void> _restoreFiles(_Session session, PlayerState player) async {
    if (session.filesRestored || !session.prefsLoaded) return;
    if (session.files.isEmpty) {
      session.filesRestored = true;
      return;
    }
    final hasSubtitles = player.tracks.subtitle.any(
      (t) => int.tryParse(t.id) != null,
    );
    final selected = player.selectedSubtitleId;
    if (!player.isLoaded ||
        (hasSubtitles && (selected == null || selected == 'auto'))) {
      return;
    }
    session.filesRestored = true;
    final controller = ref.read(playerControllerProvider.notifier);
    for (final path in session.files) {
      if (session.loaded.contains(path) || !File(path).existsSync()) continue;
      session.loaded.add(path);
      final chosen = session.subTrack == '$subtitleFilePrefix$path';
      await controller.addSubtitle(path, select: chosen);
      if (!ref.mounted || _session != session) return;
    }
  }

  Future<String> _resumeMode() async {
    try {
      final settings = await ref.read(appSettingsControllerProvider.future);
      return settings.resume;
    } on Object {
      return 'ask';
    }
  }

  /// Takes a file that failed to open back off Recent. Before its key is
  /// known, [_register] calls this again once it is.
  Future<void> _forget(_Session session) async {
    final key = session.key;
    if (key == null) return;
    await ref.read(mediaHistoryServiceProvider).removeFromRecent(key);
  }

  Future<void> _save(_Session session) async {
    final key = session.key;
    // Until the resume choice is made, the saved position is still the one
    // to offer, so nothing overwrites it.
    if (key == null || !session.settled) return;
    if (session.duration <= Duration.zero) return;
    session.savedAt = session.position;
    await ref
        .read(mediaHistoryServiceProvider)
        .savePosition(key, session.position, session.duration);
  }

  Future<void> _thumbnail(_Session session) async {
    final key = session.key;
    if (key == null || session.thumbnailDone || !session.settled) return;
    if (session.thumbnailBusy) return;
    final duration = session.duration.inMilliseconds;
    if (duration <= 0) return;
    final at = session.position;
    final last = session.thumbnailTick;
    session.thumbnailTick = at;
    final ratio = at.inMilliseconds / duration;
    final retryAt = session.thumbnailRetryAt;
    if (ratio < thumbnailRatio ||
        ratio >= completedRatio ||
        !session.playing ||
        (retryAt != null && at < retryAt)) {
      session.steadyFrom = null;
      return;
    }
    // A seek (or the resume jump) starts the wait again: the frame on
    // screen may still be from before the jump.
    final jumped =
        last != null && (at < last || at - last > positionSaveInterval ~/ 2);
    final from = session.steadyFrom;
    if (from == null || jumped) {
      session.steadyFrom = at;
      return;
    }
    if (at - from < thumbnailSteady) return;

    session.thumbnailBusy = true;
    try {
      final dir = await ref.read(thumbnailsDirProvider.future);
      final file = thumbnailFile(dir, key);
      if (file.existsSync()) {
        session.thumbnailDone = true;
        return;
      }
      await dir.create(recursive: true);
      if (!ref.mounted || _session != session) return;
      await ref.read(playerControllerProvider.notifier).saveFrame(file.path);
      session.thumbnailTries++;
      final good = await ref.read(frameJudgeProvider)(file);
      if (good || session.thumbnailTries >= thumbnailTries) {
        session.thumbnailDone = true;
        final legacy = legacyThumbnailFile(dir, key);
        if (file.existsSync() && legacy.existsSync()) legacy.deleteSync();
      } else {
        if (file.existsSync()) file.deleteSync();
        session
          ..steadyFrom = null
          ..thumbnailRetryAt = at + thumbnailRetryAfter;
      }
    } on Object {
      // A missing thumbnail only shows the placeholder.
      session.thumbnailDone = true;
    } finally {
      session.thumbnailBusy = false;
    }
  }
}

/// What is known about the file playing now.
class _Session {
  _Session(this.path);

  final String path;
  String? key;

  /// Set from a video's menu: true starts at the beginning, false
  /// resumes, null follows `player.resume` (V-05).
  bool? fromStart;

  /// Whether the file failed to open: it is kept off Recent.
  bool failed = false;

  /// Position saved from an earlier watch.
  Duration saved = Duration.zero;

  /// Whether the resume choice was started.
  bool decided = false;

  /// Whether the resume choice is done (or wasn't needed): only then is
  /// the position saved.
  bool settled = false;

  /// Home's thumbnail (V-02): whether it is saved (or given up on), being
  /// saved now, how many frames were tried, where steady playback began
  /// and the position last seen.
  bool thumbnailDone = false;
  bool thumbnailBusy = false;
  int thumbnailTries = 0;
  Duration? steadyFrom;
  Duration? thumbnailTick;

  /// After a dark or flat frame: no new try before this position.
  Duration? thumbnailRetryAt;

  /// Whether `media_prefs` was read for this file.
  bool prefsLoaded = false;

  /// Saved audio track and delay, put back by `_restoreAudio`.
  int? audioTrack;
  int audioDelayMs = 0;
  bool audioRestored = false;

  /// Saved subtitle choice: a track id, [noSubtitleTrack] or a loaded
  /// file ([subtitleFilePrefix]).
  String? subTrack;
  bool subtitlesRestored = false;

  /// Saved subtitle offset, put back by `_restoreSubtitleDelay`.
  int subDelayMs = 0;
  bool subDelayRestored = false;

  /// Subtitle files loaded for this video in earlier plays.
  List<String> files = const [];
  bool filesRestored = false;

  /// Subtitle files loaded in this play.
  final Set<String> loaded = {};

  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  bool playing = false;

  /// Position at the last save.
  Duration savedAt = Duration.zero;
}
