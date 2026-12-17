import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the Now Playing view (docs/07 — Now Playing) is open.
///
/// It opens from the mini bar and closes with Esc or its close button. The
/// shell only shows it while a song is queued, so an emptied queue hides it.
class NowPlayingController extends Notifier<bool> {
  @override
  bool build() => false;

  void open() => state = true;

  void close() => state = false;
}

final nowPlayingProvider = NotifierProvider<NowPlayingController, bool>(
  NowPlayingController.new,
);
