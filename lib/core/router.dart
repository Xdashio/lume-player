import 'package:go_router/go_router.dart';
import 'package:lume/app.dart' show AppShell;
import 'package:lume/features/home/presentation/home_screen.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/features/video_player/presentation/player_screen.dart';

/// Route table (docs/07 — navigation map).
///
/// `/home`, `/music` and `/settings` render inside [AppShell] (left rail).
/// `/player` is standalone: the video player never shows the rail.
GoRouter createRouter() {
  return GoRouter(
    initialLocation: '/home',
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(currentPath: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: '/music',
            builder: (context, state) => const MusicScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/player',
        builder: (context, state) => const PlayerScreen(),
      ),
    ],
  );
}
