import 'dart:async';

import 'package:lume/services/player_engine.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:meta/meta.dart';

/// A call recorded by [FakeEngine] for test verification.
@immutable
class RecordedCall {
  const RecordedCall(this.method, this.args);

  final String method;
  final List<Object?> args;

  @override
  String toString() => '$method($args)';
}

/// Fake engine for unit tests — records every call and emits scripted events
/// (docs/10 — Make mpv testable).
class FakeEngine implements PlayerEngine {
  FakeEngine({this.scriptedEvents = const [], Player? player}) {
    _eventsController = StreamController<EngineEvent>.broadcast();
    if (player != null) {
      _player = player;
    }
    _replayScriptedEvents();
  }

  final List<EngineEvent> scriptedEvents;
  late final StreamController<EngineEvent> _eventsController;
  final List<RecordedCall> _calls = [];
  Player? _player;

  /// The underlying media_kit Player for VideoController.
  @override
  Player get player {
    _player ??= _createPlayer();
    return _player!;
  }

  VideoController? _videoController;

  @override
  VideoController get videoController =>
      _videoController ??= VideoController(player);

  Player _createPlayer() {
    try {
      return Player();
    } catch (_) {
      throw StateError(
        'FakeEngine.player not available - media_kit Player cannot be created '
        'in test environment. Inject a Player via constructor or run with a '
        'real MediaKitEngine.',
      );
    }
  }

  @override
  Stream<EngineEvent> get events => _eventsController.stream;

  /// Values [getProperty] answers with; tests fill it in.
  final Map<String, String> properties = {};

  @override
  Future<String> getProperty(String name) async => properties[name] ?? '';

  /// All recorded calls in order.
  List<RecordedCall> get calls => List.unmodifiable(_calls);

  /// Clears recorded calls (useful between test phases).
  void clearCalls() => _calls.clear();

  void _record(String method, List<Object?> args) {
    _calls.add(RecordedCall(method, args));
  }

  void _replayScriptedEvents() {
    unawaited(() async {
      for (final event in scriptedEvents) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
        if (!_eventsController.isClosed) {
          _eventsController.add(event);
        }
      }
    }());
  }

  /// Emits an event to the event stream (for dynamic test scenarios).
  void emit(EngineEvent event) {
    if (!_eventsController.isClosed) {
      _eventsController.add(event);
    }
  }

  @override
  Future<void> open(List<String> paths, {int index = 0}) async {
    _record('open', [paths, index]);
  }

  @override
  Future<void> stop() async {
    _record('stop', const []);
    // Like media_kit: the list empties and nothing plays.
    emit(const EngineEvent.playlist(Playlist([])));
    emit(const EngineEvent.playing(false));
  }

  @override
  Future<void> add(String path) async => _record('add', [path]);

  @override
  Future<void> move(int from, int to) async => _record('move', [from, to]);

  @override
  Future<void> remove(int index) async => _record('remove', [index]);

  @override
  Future<void> jump(int index) async => _record('jump', [index]);

  @override
  Future<void> setRepeat(QueueRepeat mode) async =>
      _record('setRepeat', [mode.name]);

  @override
  Future<void> setProperty(String name, String value) async {
    _record('setProperty', [name, value]);
  }

  @override
  Future<void> command(List<String> args) async {
    _record('command', [args]);
  }

  @override
  Future<void> play() async {
    _record('play', []);
  }

  @override
  Future<void> pause() async {
    _record('pause', []);
  }

  @override
  Future<void> seek(Duration position) async {
    _record('seek', [position]);
  }

  @override
  Future<void> setRate(double rate) async {
    _record('setRate', [rate]);
  }

  @override
  Future<void> setVolume(double volume) async {
    _record('setVolume', [volume]);
  }

  @override
  Future<void> setAudioTrack(int? trackId) async {
    _record('setAudioTrack', [trackId]);
  }

  @override
  Future<void> setSubtitleTrack(int? trackId) async {
    _record('setSubtitleTrack', [trackId]);
  }

  @override
  Future<void> dispose() async {
    await _eventsController.close();
    await player.dispose();
  }
}
