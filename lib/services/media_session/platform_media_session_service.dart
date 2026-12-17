import 'dart:async';
import 'dart:io';

import 'package:flutter_media_session/flutter_media_session.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/media_session/media_session_service.dart';

/// Matches `APPLICATION_ID` in linux/CMakeLists.txt, so MPRIS points at
/// Lume's desktop entry.
const lumeAppId = 'io.github.xdashio.lume';

/// The name the OS media controls show for Lume.
const lumeDisplayName = 'Lume';

const _logTag = 'media_session';

/// [MediaSessionService] on flutter_media_session, which speaks MPRIS on
/// Linux, SMTC on Windows and Now Playing on macOS (ADR 0006).
class PlatformMediaSessionService implements MediaSessionService {
  PlatformMediaSessionService({
    required this._log,
    FlutterMediaSession? session,
    bool? isLinux,
  }) : _session = session ?? FlutterMediaSession(),
       _isLinux = isLinux ?? Platform.isLinux;

  final LoggingService _log;
  final FlutterMediaSession _session;
  final bool _isLinux;
  final _commands = StreamController<MediaCommandEvent>.broadcast();
  bool _active = false;
  bool? _canSkip;

  @override
  Stream<MediaCommandEvent> get commands => _commands.stream;

  @override
  Future<Result<void, LumeError>> start() async {
    if (_active) return const Result.success(null);
    if (_isLinux) await _setIdentity();
    final result = await _guard('start', () async {
      _session.setActionHandler(
        onPlay: () => _send(MediaCommand.play),
        onPause: () => _send(MediaCommand.pause),
        onStop: () => _send(MediaCommand.stop),
        onSkipToNext: () => _send(MediaCommand.next),
        onSkipToPrevious: () => _send(MediaCommand.previous),
        onSeekTo: (to) => _send(MediaCommand.seek, to),
      );
      await _session.activate();
    });
    _active = result.isSuccess;
    if (!_active) _session.clearActionHandler();
    return result;
  }

  @override
  Future<Result<void, LumeError>> publish(NowPlayingInfo info) async {
    if (!_active) return const Result.success(null);
    return _guard('publish', () async {
      await _offerSkip(info.canSkip);
      await _platform.updateMetadata(
        MediaMetadata(
          title: info.title,
          artist: info.artist,
          album: info.album,
          artworkUri: info.artUri,
          duration: info.duration,
        ),
      );
    });
  }

  @override
  Future<Result<void, LumeError>> updatePlayback({
    required bool playing,
    required Duration position,
  }) async {
    if (!_active) return const Result.success(null);
    return _guard(
      'updatePlayback',
      () => _platform.updatePlaybackState(
        PlaybackState(
          status: playing ? PlaybackStatus.playing : PlaybackStatus.paused,
          position: position,
        ),
      ),
    );
  }

  @override
  Future<Result<void, LumeError>> clear() async {
    if (!_active) return const Result.success(null);
    return _guard('clear', () async {
      await _platform.updatePlaybackState(
        const PlaybackState(status: PlaybackStatus.idle),
      );
      await _platform.updateMetadata(const MediaMetadata());
    });
  }

  @override
  Future<void> dispose() async {
    if (_active) {
      _active = false;
      await _guard('dispose', _session.deactivate);
    }
    await _commands.close();
  }

  FlutterMediaSessionPlatform get _platform =>
      FlutterMediaSessionPlatform.instance;

  /// MPRIS shows "Lume" and links to its desktop entry. Without it the
  /// session still works under the process name, so a failure only logs.
  Future<void> _setIdentity() => _guard(
    'setAppId',
    () => _session.setAppId(lumeAppId, displayName: lumeDisplayName),
  );

  /// Next and Previous are greyed out for a video.
  Future<void> _offerSkip(bool canSkip) async {
    if (_canSkip == canSkip) return;
    await _platform.updateAvailableActions({
      MediaAction.play,
      MediaAction.pause,
      MediaAction.stop,
      MediaAction.seekTo,
      if (canSkip) ...{MediaAction.skipToNext, MediaAction.skipToPrevious},
    });
    _canSkip = canSkip;
  }

  void _send(MediaCommand command, [Duration? position]) {
    if (_commands.isClosed) return;
    _commands.add(MediaCommandEvent(command, position));
  }

  Future<Result<void, LumeError>> _guard(
    String what,
    Future<void> Function() call,
  ) async {
    try {
      await call();
      return const Result.success(null);
    } on Object catch (error, stackTrace) {
      unawaited(
        _log.error(
          _logTag,
          'OS media session $what failed',
          error: error,
          stackTrace: stackTrace,
        ),
      );
      return Result.failure(
        LumeError(
          code: LumeErrorCode.unknown,
          message: 'OS media session $what failed',
          cause: error,
        ),
      );
    }
  }
}
