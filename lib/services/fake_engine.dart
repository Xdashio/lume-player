import 'dart:async';
import 'package:lume/services/player_engine.dart';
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
  FakeEngine({this.scriptedEvents = const []}) {
    _eventsController = StreamController<EngineEvent>.broadcast();
    _replayScriptedEvents();
  }

  final List<EngineEvent> scriptedEvents;
  late final StreamController<EngineEvent> _eventsController;
  final List<RecordedCall> _calls = [];

  @override
  Stream<EngineEvent> get events => _eventsController.stream;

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
  }
}
