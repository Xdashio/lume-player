import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:material_ui/material_ui.dart';

/// One place in the app's history: a route, plus the Music section the
/// sidebar picked when the route is `/music` (D-05).
typedef NavEntry = ({String location, int musicTab});

/// The pages visited, oldest first, and where Back and Forward stand.
typedef NavState = ({List<NavEntry> entries, int index});

/// Back and forward through the pages of the app (docs/07 — History).
/// The player is never an entry: leaving it returns to the page before.
class NavHistory extends Notifier<NavState> {
  /// History stops growing here; the oldest entries drop off.
  static const limit = 100;

  @override
  NavState build() => (entries: const [], index: -1);

  bool get canGoBack => state.index > 0;
  bool get canGoForward => state.index < state.entries.length - 1;

  /// The page shown now, or null before the first one.
  NavEntry? get current => state.index < 0 ? null : state.entries[state.index];

  /// While Back or Forward moves, the route and section change in two
  /// steps, maybe a microtask apart; neither is a new page. Recording
  /// waits until the target shows, or the event loop has moved on.
  NavEntry? _pending;

  /// Adds [entry] after the current one and drops what was ahead of it.
  void record(NavEntry entry) {
    if (_pending != null) {
      if (entry == _pending) _pending = null;
      return;
    }
    if (current == entry) return;
    var entries = [...state.entries.take(state.index + 1), entry];
    if (entries.length > limit) {
      entries = entries.sublist(entries.length - limit);
    }
    state = (entries: entries, index: entries.length - 1);
  }

  /// Moves [by] entries (−1 back, +1 forward), runs [go] to show it, and
  /// returns whether it moved.
  bool step(int by, void Function(NavEntry entry) go) {
    final index = state.index + by;
    if (index < 0 || index >= state.entries.length) return false;
    final target = state.entries[index];
    state = (entries: state.entries, index: index);
    _pending = target;
    Timer.run(() {
      if (identical(_pending, target)) _pending = null;
    });
    go(target);
    return true;
  }
}

final navHistoryProvider = NotifierProvider<NavHistory, NavState>(
  NavHistory.new,
);

/// Scroll offsets of the shell's pages, kept across visits so Back lands
/// where the user left a page. Each route has its own bucket otherwise.
final navPageStorage = PageStorageBucket();

/// The entry for [location]; the Music section counts only on the Music
/// page itself, so picking a section elsewhere is not a page of its own.
NavEntry entryFor(String location, int musicTab) =>
    (location: location, musicTab: location == '/music' ? musicTab : 0);

/// Whether [location] goes into the history: the player and the debug
/// spike never do.
bool isHistoryPage(String location) =>
    location.isNotEmpty &&
    !location.startsWith('/player') &&
    !location.startsWith('/spike');

/// Records each page the router shows, and each Music section the sidebar
/// picks, into [navHistoryProvider].
class NavHistoryScope extends ConsumerStatefulWidget {
  const NavHistoryScope({required this.router, required this.child, super.key});

  final GoRouter router;
  final Widget child;

  @override
  ConsumerState<NavHistoryScope> createState() => _NavHistoryScopeState();
}

class _NavHistoryScopeState extends ConsumerState<NavHistoryScope> {
  @override
  void initState() {
    super.initState();
    widget.router.routerDelegate.addListener(_onRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) => _onRoute());
  }

  @override
  void dispose() {
    widget.router.routerDelegate.removeListener(_onRoute);
    super.dispose();
  }

  // The top page's own location: a pushed album page, not the Music page
  // under it.
  String get _location => widget.router.state.uri.toString();

  // The router can announce a route while the tree builds, when no
  // provider may change; record once that work is done.
  void _onRoute() => scheduleMicrotask(_record);

  void _record() {
    if (!mounted) return;
    final location = _location;
    if (!isHistoryPage(location)) return;
    ref
        .read(navHistoryProvider.notifier)
        .record(entryFor(location, ref.read(musicTabProvider)));
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(musicTabProvider, (_, _) => _onRoute());
    return widget.child;
  }
}

/// Goes back (−1) or forward (+1) in the history. Returns whether it moved.
bool stepHistory(WidgetRef ref, BuildContext context, int by) {
  final router = GoRouter.of(context);
  return ref.read(navHistoryProvider.notifier).step(by, (entry) {
    if (entry.location == '/music') {
      ref.read(musicTabProvider.notifier).select(entry.musicTab);
    }
    router.go(entry.location);
  });
}

/// Where the video player's Back goes: the page shown before it.
void leaveToPreviousPage(WidgetRef ref, BuildContext context) {
  final entry = ref.read(navHistoryProvider.notifier).current;
  if (entry != null && entry.location == '/music') {
    ref.read(musicTabProvider.notifier).select(entry.musicTab);
  }
  GoRouter.of(context).go(entry?.location ?? '/home');
}
