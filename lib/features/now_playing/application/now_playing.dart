import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The tabs on the right of Now Playing (docs/07 — Now Playing).
enum NowPlayingTab { lyrics, queue }

/// Which tab Now Playing shows. It stays as the user left it, so reopening
/// the view comes back to the same tab.
class NowPlayingTabController extends Notifier<NowPlayingTab> {
  @override
  NowPlayingTab build() => NowPlayingTab.lyrics;

  // ignore: use_setters_to_change_properties
  void select(NowPlayingTab tab) => state = tab;
}

final nowPlayingTabProvider =
    NotifierProvider<NowPlayingTabController, NowPlayingTab>(
      NowPlayingTabController.new,
    );

/// Whether the Now Playing view (docs/07 — Now Playing) is open.
///
/// It opens from the mini bar and closes with Esc or its close button. The
/// shell only shows it while a song is queued, so an emptied queue hides it.
class NowPlayingController extends Notifier<bool> {
  @override
  bool build() => false;

  void open() => state = true;

  void close() => state = false;

  /// Ctrl+L and the mini bar's lyrics button (docs/08): opens Now Playing
  /// on the Lyrics tab, or closes it when the lyrics already show.
  void toggleLyrics() {
    final tabs = ref.read(nowPlayingTabProvider.notifier);
    if (state && ref.read(nowPlayingTabProvider) == NowPlayingTab.lyrics) {
      close();
      return;
    }
    tabs.select(NowPlayingTab.lyrics);
    open();
  }
}

final nowPlayingProvider = NotifierProvider<NowPlayingController, bool>(
  NowPlayingController.new,
);
