import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';

/// Played time after which a video's decoder line goes to the log.
const decoderLogAfter = Duration(seconds: 10);

/// Writes how each video is decoded to lume.log: the hardware decoder in
/// use (or the CPU), the codec and the dropped frames. Once after
/// [decoderLogAfter] of playback, and again on each pause, so a glitch
/// someone paused on can be matched to the decoder that drew it.
class DecoderLog extends Notifier<void> {
  String? _logged;

  @override
  void build() {
    ref.listen<PlayerState>(playerControllerProvider, _onPlayer);
  }

  void _onPlayer(PlayerState? previous, PlayerState next) {
    final media = next.media;
    if (next.mode != PlaybackMode.video || media == null) return;
    final firstLook = _logged != media && next.position >= decoderLogAfter;
    final paused =
        previous != null &&
        previous.media == media &&
        previous.playing &&
        !next.playing;
    if (!firstLook && !paused) return;
    _logged = media;
    unawaited(_write(paused ? 'paused' : 'playing'));
  }

  Future<void> _write(String when) async {
    try {
      final report = await ref.read(playerServiceProvider).videoDecoderReport();
      if (!ref.mounted) return;
      await ref
          .read(loggingServiceProvider)
          .info('VideoDecoder', '$when: $report');
    } on Object {
      // The log is a help, never a reason to fail playback.
    }
  }
}

/// The decoder log, started once at launch.
final decoderLogProvider = NotifierProvider<DecoderLog, void>(DecoderLog.new);
