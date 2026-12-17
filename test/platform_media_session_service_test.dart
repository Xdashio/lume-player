import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_media_session/flutter_media_session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/media_session/media_session_service.dart';
import 'package:lume/services/media_session/platform_media_session_service.dart';

/// The plugin's native side in memory.
class FakePlatform extends FlutterMediaSessionPlatform {
  FakePlatform({this.activateFails = false});

  final bool activateFails;
  final actions = StreamController<MediaAction>.broadcast();
  final calls = <String>[];
  MediaMetadata? metadata;
  PlaybackState? playback;
  Set<MediaAction>? available;

  @override
  Stream<MediaAction> get onMediaAction => actions.stream;

  @override
  Future<void> activate() async {
    calls.add('activate');
    if (activateFails) throw Exception('no session bus');
  }

  @override
  Future<void> deactivate() async => calls.add('deactivate');

  @override
  Future<void> setAppId(
    String id, {
    String? displayName,
    String? iconPath,
  }) async => calls.add('setAppId $id $displayName');

  @override
  Future<void> updateMetadata(MediaMetadata metadata) async {
    calls.add('metadata');
    this.metadata = metadata;
  }

  @override
  Future<void> updatePlaybackState(PlaybackState state) async {
    calls.add('playback');
    playback = state;
  }

  @override
  Future<void> updateAvailableActions(Set<MediaAction>? actions) async {
    calls.add('actions');
    available = actions;
  }
}

/// Keeps errors in memory instead of a log file.
class RecordingLog extends LoggingService {
  final errors = <String>[];

  @override
  Future<void> error(
    String service,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) async => errors.add(message);
}

const _song = NowPlayingInfo(
  title: 'Blue Hour',
  artist: 'Ada North',
  album: 'Night Lines',
  artUri: 'file:///cache/art/abc.jpg',
  duration: Duration(minutes: 3),
  canSkip: true,
);

void main() {
  late FakePlatform platform;
  late RecordingLog log;
  late PlatformMediaSessionService service;

  PlatformMediaSessionService make({
    bool isLinux = true,
    bool activateFails = false,
  }) {
    platform = FakePlatform(activateFails: activateFails);
    FlutterMediaSessionPlatform.instance = platform;
    log = RecordingLog();
    return PlatformMediaSessionService(log: log, isLinux: isLinux);
  }

  // flutter_test pretends to be Android, where activate asks for the
  // notification permission first.
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.linux);

  tearDown(() async {
    await service.dispose();
    debugDefaultTargetPlatformOverride = null;
  });

  test('start names Lume on Linux, then activates', () async {
    service = make();

    final started = await service.start();

    expect(started.isSuccess, isTrue);
    expect(platform.calls, [
      'setAppId $lumeAppId $lumeDisplayName',
      'activate',
    ]);
  });

  test('start leaves the app id alone off Linux', () async {
    service = make(isLinux: false);

    await service.start();

    expect(platform.calls, ['activate']);
  });

  test('a failed start is logged and later calls do nothing', () async {
    service = make(activateFails: true);

    final started = await service.start();
    await service.publish(_song);
    await service.updatePlayback(playing: true, position: Duration.zero);
    await service.clear();

    expect(started.isSuccess, isFalse);
    expect(log.errors, ['OS media session start failed']);
    expect(platform.calls, [
      'setAppId $lumeAppId $lumeDisplayName',
      'activate',
    ]);
  });

  test('publish sends the metadata and offers skip for music', () async {
    service = make();
    await service.start();

    await service.publish(_song);

    expect(platform.metadata?.title, 'Blue Hour');
    expect(platform.metadata?.artist, 'Ada North');
    expect(platform.metadata?.album, 'Night Lines');
    expect(platform.metadata?.artworkUri, 'file:///cache/art/abc.jpg');
    expect(platform.metadata?.duration, const Duration(minutes: 3));
    expect(
      platform.available?.map((a) => a.name),
      containsAll(['skipToNext', 'skipToPrevious', 'seekTo']),
    );
  });

  test('a video greys out skip, and actions only change when needed', () async {
    service = make();
    await service.start();

    await service.publish(_song);
    await service.publish(_song);
    await service.publish(
      const NowPlayingInfo(title: 'Cool Film', canSkip: false),
    );

    expect(platform.calls.where((c) => c == 'actions'), hasLength(2));
    expect(
      platform.available?.map((a) => a.name),
      isNot(contains('skipToNext')),
    );
  });

  test('playback and clear map to the platform states', () async {
    service = make();
    await service.start();

    await service.updatePlayback(
      playing: true,
      position: const Duration(seconds: 5),
    );
    expect(platform.playback?.status, PlaybackStatus.playing);
    expect(platform.playback?.position, const Duration(seconds: 5));

    await service.updatePlayback(playing: false, position: Duration.zero);
    expect(platform.playback?.status, PlaybackStatus.paused);

    await service.clear();
    expect(platform.playback?.status, PlaybackStatus.idle);
    expect(platform.metadata?.title, isNull);
  });

  test('OS actions come out as commands', () async {
    service = make();
    await service.start();
    final got = <MediaCommandEvent>[];
    final sub = service.commands.listen(got.add);

    platform.actions
      ..add(MediaAction.play)
      ..add(MediaAction.pause)
      ..add(MediaAction.skipToNext)
      ..add(MediaAction.skipToPrevious)
      ..add(MediaAction.stop)
      ..add(const MediaAction('seekTo', seekPosition: Duration(seconds: 30)));
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();

    expect(got, const [
      MediaCommandEvent(MediaCommand.play),
      MediaCommandEvent(MediaCommand.pause),
      MediaCommandEvent(MediaCommand.next),
      MediaCommandEvent(MediaCommand.previous),
      MediaCommandEvent(MediaCommand.stop),
      MediaCommandEvent(MediaCommand.seek, Duration(seconds: 30)),
    ]);
  });

  test('a platform error is logged and returned, not thrown', () async {
    service = make();
    await service.start();
    FlutterMediaSessionPlatform.instance = _ThrowingPlatform();

    final result = await service.publish(_song);

    expect(result.isSuccess, isFalse);
    expect(log.errors, ['OS media session publish failed']);
  });

  test('dispose deactivates once', () async {
    service = make();
    await service.start();

    await service.dispose();

    expect(platform.calls.last, 'deactivate');
  });
}

class _ThrowingPlatform extends FakePlatform {
  @override
  Future<void> updateAvailableActions(Set<MediaAction>? actions) =>
      throw Exception('channel gone');
}
