import 'dart:async';

import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/services/media_session/media_session_service.dart';

/// A [MediaSessionService] in memory: records what Lume shows and lets a
/// test send OS requests with [send]. No D-Bus, SMTC or Now Playing.
class FakeMediaSessionService implements MediaSessionService {
  FakeMediaSessionService({this.startFails = false});

  /// Makes [start] fail, as when there is no session bus.
  final bool startFails;

  final _commands = StreamController<MediaCommandEvent>.broadcast();

  /// Everything shown, in order: a [NowPlayingInfo], a playback record
  /// `(playing, position)` or the string `'clear'`.
  final List<Object> shown = [];
  bool started = false;
  bool disposed = false;

  List<NowPlayingInfo> get published =>
      shown.whereType<NowPlayingInfo>().toList();

  List<({bool playing, Duration position})> get playback =>
      shown.whereType<({bool playing, Duration position})>().toList();

  int get clears => shown.where((s) => s == 'clear').length;

  /// Sends a request as if it came from the OS.
  void send(MediaCommand command, [Duration? position]) =>
      _commands.add(MediaCommandEvent(command, position));

  @override
  Stream<MediaCommandEvent> get commands => _commands.stream;

  @override
  Future<Result<void, LumeError>> start() async {
    if (startFails) {
      return const Result.failure(
        LumeError(code: LumeErrorCode.unknown, message: 'no session bus'),
      );
    }
    started = true;
    return const Result.success(null);
  }

  @override
  Future<Result<void, LumeError>> publish(NowPlayingInfo info) async {
    shown.add(info);
    return const Result.success(null);
  }

  @override
  Future<Result<void, LumeError>> updatePlayback({
    required bool playing,
    required Duration position,
  }) async {
    shown.add((playing: playing, position: position));
    return const Result.success(null);
  }

  @override
  Future<Result<void, LumeError>> clear() async {
    shown.add('clear');
    return const Result.success(null);
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await _commands.close();
  }
}
