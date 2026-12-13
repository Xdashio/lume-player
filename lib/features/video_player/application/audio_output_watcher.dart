import 'dart:async';

import 'package:lume/services/audio_output.dart';
import 'package:lume/services/output_delay_store.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:riverpod/riverpod.dart' show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'audio_output_watcher.g.dart';

/// How often the output is looked up again while a file is open.
const outputCheckInterval = Duration(seconds: 3);

@Riverpod(keepAlive: true)
AudioOutputProbe audioOutputProbe(Ref ref) =>
    SystemAudioOutputProbe(ref.watch(playerServiceProvider).engine);

/// Keeps the player's audio output current while a file is open, and
/// applies the delay saved for it (P2-05b): plug in Bluetooth headphones
/// and their delay is back within a few seconds.
@Riverpod(keepAlive: true)
class AudioOutputWatcher extends _$AudioOutputWatcher {
  Timer? _timer;
  bool _checking = false;

  @override
  void build() {
    ref
      ..onDispose(() => _timer?.cancel())
      ..listen(
        playerControllerProvider.select((PlayerState s) => s.media != null),
        (_, open) => open ? _start() : _stop(),
        fireImmediately: true,
      );
  }

  void _start() {
    if (_timer != null) return;
    unawaited(check());
    _timer = Timer.periodic(outputCheckInterval, (_) => unawaited(check()));
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  /// Looks up the output now; a new one gets its saved delay.
  Future<void> check() async {
    if (_checking) return;
    _checking = true;
    try {
      final output = await ref.read(audioOutputProbeProvider).current();
      if (!ref.mounted) return;
      final player = ref.read(playerControllerProvider);
      if (output.id == player.audioOutput?.id) {
        if (output != player.audioOutput) {
          // Same device, new name: keep its delay.
          await ref
              .read(playerControllerProvider.notifier)
              .setAudioOutput(output, player.outputDelayMs);
        }
        return;
      }
      final delay = await ref
          .read(outputDelayStoreProvider)
          .delayFor(output.id);
      if (!ref.mounted) return;
      await ref
          .read(playerControllerProvider.notifier)
          .setAudioOutput(output, delay);
    } on Object {
      // Can't tell where the sound plays: keep what we have.
    } finally {
      _checking = false;
    }
  }

  /// Sets and saves the delay for the current output.
  Future<void> setDelay(int ms) async {
    final controller = ref.read(playerControllerProvider.notifier);
    await controller.setOutputDelay(ms);
    final player = ref.read(playerControllerProvider);
    final output = player.audioOutput;
    if (output == null) return;
    await ref
        .read(outputDelayStoreProvider)
        .save(output.id, output.label, player.outputDelayMs);
  }

  /// Moves the current output's delay by [deltaMs].
  Future<void> nudgeDelay(int deltaMs) =>
      setDelay(ref.read(playerControllerProvider).outputDelayMs + deltaMs);
}
