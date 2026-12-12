import 'dart:async';

import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:meta/meta.dart';
import 'package:riverpod/riverpod.dart' show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sleep_timer.g.dart';

/// Sleep timer choices in minutes (docs/07).
const sleepTimerMinutes = [15, 30, 45, 60, 90];

/// The sound fades out over this long before the timer pauses (docs/04).
const sleepFade = Duration(seconds: 10);

/// How often the countdown and the fade step.
const sleepTick = Duration(milliseconds: 250);

enum SleepMode { off, minutes, endOfFile }

/// What the sleep timer is doing.
@immutable
class SleepTimerState {
  const SleepTimerState.off({this.fired = false})
    : mode = SleepMode.off,
      minutes = null,
      remaining = Duration.zero;

  const SleepTimerState.minutes(int this.minutes, this.remaining)
    : mode = SleepMode.minutes,
      fired = false;

  const SleepTimerState.endOfFile()
    : mode = SleepMode.endOfFile,
      minutes = null,
      remaining = Duration.zero,
      fired = false;

  final SleepMode mode;

  /// The choice picked (15–90), for [SleepMode.minutes].
  final int? minutes;

  /// Time left, in whole seconds, for [SleepMode.minutes].
  final Duration remaining;

  /// True once the timer has just paused the video.
  final bool fired;

  bool get active => mode != SleepMode.off;

  @override
  bool operator ==(Object other) =>
      other is SleepTimerState &&
      other.mode == mode &&
      other.minutes == minutes &&
      other.remaining == remaining &&
      other.fired == fired;

  @override
  int get hashCode => Object.hash(mode, minutes, remaining, fired);

  @override
  String toString() => 'SleepTimerState($mode, $minutes, $remaining, $fired)';
}

/// App-side sleep timer (docs/04): counts down while a file is open, fades
/// the sound over the last 10 s, pauses and puts the volume back. "End of
/// file" has mpv stop at the end of the current file. Opening nothing (back
/// to Home) turns it off.
@Riverpod(keepAlive: true)
class SleepTimer extends _$SleepTimer {
  Timer? _timer;
  Duration _left = Duration.zero;

  /// The user's volume when the fade began, put back after the pause.
  double? _fadeFrom;

  @override
  SleepTimerState build() {
    final service = ref.watch(playerServiceProvider);
    final events = service.events.listen((event) {
      event.mapOrNull(completed: (_) => unawaited(_onCompleted()));
    });
    ref
      ..onDispose(() {
        _timer?.cancel();
        unawaited(events.cancel());
      })
      ..listen(
        playerControllerProvider.select((PlayerState s) => s.media != null),
        (_, open) {
          if (!open && state.active) unawaited(cancel());
        },
      );
    return const SleepTimerState.off();
  }

  PlayerController get _player => ref.read(playerControllerProvider.notifier);
  PlayerService get _service => ref.read(playerServiceProvider);

  /// Pauses after [minutes]; picking again starts the count over.
  Future<void> start(int minutes) async {
    await _stop(restoreVolume: true);
    _left = Duration(minutes: minutes);
    state = SleepTimerState.minutes(minutes, _left);
    _timer = Timer.periodic(sleepTick, (_) => unawaited(_tick()));
  }

  /// Pauses when the current file ends.
  Future<void> startEndOfFile() async {
    await _stop(restoreVolume: true);
    state = const SleepTimerState.endOfFile();
    await _service.setStopAtEndOfFile(always: true);
  }

  /// Turns the timer off, putting back the volume if it was fading.
  Future<void> cancel() async {
    await _stop(restoreVolume: true);
    state = const SleepTimerState.off();
  }

  Future<void> _stop({required bool restoreVolume}) async {
    _timer?.cancel();
    _timer = null;
    final from = _fadeFrom;
    _fadeFrom = null;
    if (restoreVolume && from != null) await _player.setVolume(from);
    if (state.mode == SleepMode.endOfFile) {
      await _service.setStopAtEndOfFile(always: false);
    }
  }

  Future<void> _tick() async {
    if (state.mode != SleepMode.minutes) return;
    _left -= sleepTick;
    if (_left <= Duration.zero) return _fire();
    final shown = Duration(seconds: (_left.inMilliseconds / 1000).ceil());
    if (shown != state.remaining) {
      state = SleepTimerState.minutes(state.minutes!, shown);
    }
    if (_left <= sleepFade) {
      final from = _fadeFrom ??= ref.read(playerControllerProvider).volume;
      await _player.setVolume(
        from * _left.inMilliseconds / sleepFade.inMilliseconds,
      );
    }
  }

  Future<void> _onCompleted() async {
    if (state.mode == SleepMode.endOfFile) await _fire();
  }

  Future<void> _fire() async {
    final from = _fadeFrom;
    _timer?.cancel();
    _timer = null;
    _fadeFrom = null;
    await _service.pause();
    if (from != null) await _player.setVolume(from);
    if (state.mode == SleepMode.endOfFile) {
      await _service.setStopAtEndOfFile(always: false);
    }
    state = const SleepTimerState.off(fired: true);
  }
}
