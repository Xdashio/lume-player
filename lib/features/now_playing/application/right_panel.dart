import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/now_playing/application/now_playing.dart';
import 'package:material_ui/material_ui.dart';

/// Where the queue page lives on narrow windows.
const queuePagePath = '/music/queue';

/// Which tab the right panel (D-07) shows, or null while it is closed.
///
/// The panel only shows on windows at least [LumeRightPanel.showFrom]
/// wide and while a song is queued; it remembers its tab while hidden.
class RightPanelController extends Notifier<NowPlayingTab?> {
  @override
  NowPlayingTab? build() => null;

  // ignore: use_setters_to_change_properties
  void open(NowPlayingTab tab) => state = tab;

  void close() => state = null;

  /// Opens the panel on [tab], or closes it when [tab] already shows.
  void toggle(NowPlayingTab tab) => state = state == tab ? null : tab;
}

final rightPanelProvider =
    NotifierProvider<RightPanelController, NowPlayingTab?>(
      RightPanelController.new,
    );

/// Whether a window [width] wide has room for the right panel.
bool rightPanelFits(double width) => width >= LumeRightPanel.showFrom;

/// Ctrl+L and the mini bar's lyrics button: the panel's Lyrics tab on a
/// wide window, the Now Playing overlay on a narrow one.
void toggleLyrics(WidgetRef ref, double windowWidth) {
  if (rightPanelFits(windowWidth)) {
    ref.read(rightPanelProvider.notifier).toggle(NowPlayingTab.lyrics);
  } else {
    ref.read(nowPlayingProvider.notifier).toggleLyrics();
  }
}

/// Whether the lyrics show now, in the panel or in Now Playing.
bool lyricsShowing(WidgetRef ref, double windowWidth) =>
    rightPanelFits(windowWidth)
    ? ref.watch(rightPanelProvider) == NowPlayingTab.lyrics
    : ref.watch(nowPlayingProvider) &&
          ref.watch(nowPlayingTabProvider) == NowPlayingTab.lyrics;

/// Opens the queue: the panel's Queue tab on a wide window, the queue page
/// on a narrow one.
void openQueue(BuildContext context, WidgetRef ref) {
  if (rightPanelFits(MediaQuery.sizeOf(context).width)) {
    ref.read(rightPanelProvider.notifier).open(NowPlayingTab.queue);
  } else {
    context.go(queuePagePath);
  }
}

/// The mini bar's queue button: like [openQueue], but closes the queue
/// when it already shows. [currentPath] is the route above the bar.
void toggleQueue(BuildContext context, WidgetRef ref, String currentPath) {
  if (rightPanelFits(MediaQuery.sizeOf(context).width)) {
    ref.read(rightPanelProvider.notifier).toggle(NowPlayingTab.queue);
  } else if (currentPath != queuePagePath) {
    unawaited(context.push(queuePagePath));
  } else if (context.canPop()) {
    context.pop();
  } else {
    context.go('/music');
  }
}
