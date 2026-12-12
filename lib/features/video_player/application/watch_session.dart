import 'dart:async';
import 'dart:io';

import 'package:lume/core/result.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'watch_session.g.dart';

/// Played time between two position saves (docs/04 — Resume logic).
const positionSaveInterval = Duration(seconds: 5);

/// Share of the duration at which Home's thumbnail is taken (docs/07).
const thumbnailRatio = 0.10;

/// An offer to resume `path` at `position`, shown as a toast.
typedef ResumeOffer = ({String path, Duration position});

/// Watches what plays and keeps its history (docs/04 — Resume logic).
///
/// For each opened video: registers it by media key, offers or applies the
/// saved position per `player.resume`, saves the position every 5s of
/// playback, on pause, on a new file and on close, and takes Home's
/// thumbnail at 10%. The state is the pending resume offer, if any.
@Riverpod(keepAlive: true)
class WatchSession extends _$WatchSession {
  _Session? _session;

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

  /// Saves the current file's position now (the app is closing).
  Future<void> flush() async {
    final session = _session;
    if (session != null) await _save(session);
  }

  // ---------------------------------------------------------------- events

  void _onPlayer(PlayerState? previous, PlayerState next) {
    if (next.media != _session?.path) {
      final old = _session;
      if (old != null) unawaited(_save(old));
      if (state != null) state = null;
      final media = next.media;
      _session = media == null ? null : _Session(media);
      if (_session case final session?) unawaited(_register(session));
    }
    final session = _session;
    if (session == null) return;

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
        await _decide(session);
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

    final mode = await _resumeMode();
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

  Future<String> _resumeMode() async {
    try {
      final settings = await ref.read(appSettingsControllerProvider.future);
      return settings.resume;
    } on Object {
      return 'ask';
    }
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
    if (key == null || session.thumbnailTried || !session.settled) return;
    final duration = session.duration.inMilliseconds;
    if (duration <= 0) return;
    final ratio = session.position.inMilliseconds / duration;
    if (ratio < thumbnailRatio || ratio >= completedRatio) return;
    session.thumbnailTried = true;
    try {
      final dir = await ref.read(thumbnailsDirProvider.future);
      final file = File(p.join(dir.path, '$key.jpg'));
      if (file.existsSync()) return;
      await dir.create(recursive: true);
      if (!ref.mounted || _session != session) return;
      await ref.read(playerControllerProvider.notifier).saveFrame(file.path);
    } on Object {
      // A missing thumbnail only shows the placeholder.
    }
  }
}

/// What is known about the file playing now.
class _Session {
  _Session(this.path);

  final String path;
  String? key;

  /// Position saved from an earlier watch.
  Duration saved = Duration.zero;

  /// Whether the resume choice was started.
  bool decided = false;

  /// Whether the resume choice is done (or wasn't needed): only then is
  /// the position saved.
  bool settled = false;
  bool thumbnailTried = false;

  Duration position = Duration.zero;
  Duration duration = Duration.zero;
  bool playing = false;

  /// Position at the last save.
  Duration savedAt = Duration.zero;
}
