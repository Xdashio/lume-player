import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/features/media_session/application/now_playing.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/services/library_service.dart';
import 'package:lume/services/media_session/media_session_provider.dart';
import 'package:lume/services/media_session/media_session_service.dart';
import 'package:lume/services/player_controller.dart';

/// How often the position goes to the OS while it plays. The OS moves the
/// clock on by itself in between, so once a second is plenty.
const mediaSessionPositionInterval = Duration(seconds: 1);

/// A position change bigger than this between two player updates is a
/// seek, and goes to the OS at once.
const _seekJump = Duration(seconds: 1);

/// Keeps the OS media session (docs/05, OS media controls) in step with
/// the player and the music queue, and passes the OS requests (media
/// keys, MPRIS, SMTC, Now Playing) back to them. Active for music and
/// video.
class MediaSessionController extends Notifier<void> {
  late MediaSessionService _service;
  bool _started = false;
  String? _artDir;
  NowPlayingInfo? _shownInfo;
  bool? _shownPlaying;
  Duration _lastPosition = Duration.zero;
  bool _cleared = false;
  Timer? _ticker;
  Future<void> _queue = Future.value();

  @override
  void build() {
    _service = ref.watch(mediaSessionServiceProvider);
    final commands = _service.commands.listen(_onCommand);
    ref
      ..listen(playerControllerProvider, (_, _) => _sync())
      ..listen(musicPlaybackProvider, (_, _) => _sync())
      ..onDispose(() {
        unawaited(commands.cancel());
        _ticker?.cancel();
      });
  }

  /// Registers with the OS and shows what plays now. If the OS session
  /// can't start, the service has logged it and Lume works without it.
  Future<void> start() async {
    final started = await _service.start();
    if (!ref.mounted || !started.isSuccess) return;
    try {
      _artDir = await ref.read(coverArtDirProvider.future);
    } on Object {
      _artDir = null; // No cover cache: the session shows no art.
    }
    if (!ref.mounted) return;
    _started = true;
    _sync();
  }

  NowPlaying? get _now => nowPlaying(
    ref.read(playerControllerProvider),
    ref.read(musicPlaybackProvider),
    artDir: _artDir,
  );

  void _sync() {
    if (!_started) return;
    final now = _now;
    if (now == null) return _clear();
    _cleared = false;
    final jumped = (now.position - _lastPosition).abs() > _seekJump;
    _lastPosition = now.position;
    if (now.info != _shownInfo) {
      _shownInfo = now.info;
      _run(() => _service.publish(now.info));
      _showPlayback(now);
    } else if (now.playing != _shownPlaying || jumped) {
      _showPlayback(now);
    }
    _keepTicking(now.playing);
  }

  void _clear() {
    _ticker?.cancel();
    _ticker = null;
    _shownInfo = null;
    _shownPlaying = null;
    if (_cleared) return;
    _cleared = true;
    _run(_service.clear);
  }

  void _showPlayback(NowPlaying now) {
    _shownPlaying = now.playing;
    _run(
      () =>
          _service.updatePlayback(playing: now.playing, position: now.position),
    );
  }

  /// While it plays, the position goes out once a second.
  void _keepTicking(bool playing) {
    if (!playing) {
      _ticker?.cancel();
      _ticker = null;
      return;
    }
    _ticker ??= Timer.periodic(mediaSessionPositionInterval, (_) {
      final now = _now;
      if (now != null) _showPlayback(now);
    });
  }

  /// Service calls go out one at a time, in order. Failures are logged by
  /// the service.
  void _run(Future<Object?> Function() call) {
    _queue = _queue.then((_) => call()).then((_) {}, onError: (_) {});
  }

  void _onCommand(MediaCommandEvent event) {
    final now = _now;
    if (now == null) return;
    unawaited(now.isMusic ? _music(event, now) : _video(event));
  }

  Future<void> _music(MediaCommandEvent event, NowPlaying now) async {
    final music = ref.read(musicPlaybackProvider.notifier);
    switch (event.command) {
      case MediaCommand.play:
        if (!now.playing) await music.toggle();
      case MediaCommand.pause:
      case MediaCommand.stop:
        if (now.playing) await music.toggle();
      case MediaCommand.next:
        await music.next();
      case MediaCommand.previous:
        await music.previous();
      case MediaCommand.seek:
        final to = event.position;
        if (to != null) await music.seek(to);
    }
  }

  Future<void> _video(MediaCommandEvent event) async {
    final player = ref.read(playerControllerProvider.notifier);
    switch (event.command) {
      case MediaCommand.play:
        await player.play();
      case MediaCommand.pause:
      case MediaCommand.stop:
        await player.pause();
      case MediaCommand.seek:
        final to = event.position;
        if (to != null) await player.seek(to);
      case MediaCommand.next:
      case MediaCommand.previous:
        // A video has no next or previous (they are greyed out).
        break;
    }
  }
}

final mediaSessionControllerProvider =
    NotifierProvider<MediaSessionController, void>(MediaSessionController.new);
