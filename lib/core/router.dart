import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart' show AppShell;
import 'package:lume/core/theme/theme.dart';
import 'package:lume/features/home/presentation/home_screen.dart';
import 'package:lume/features/music_library/presentation/detail_pages.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/playlists/presentation/playlist_page.dart';
import 'package:lume/features/queue/presentation/queue_screen.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/features/video_player/presentation/player_screen.dart';
import 'package:lume/features/video_player/presentation/spike_screen.dart';
import 'package:lume/features/videos/presentation/show_page.dart';
import 'package:lume/features/videos/presentation/shows_page.dart';
import 'package:lume/features/videos/presentation/video_shelf_page.dart';
import 'package:material_ui/material_ui.dart';

const _startOnSpike = bool.fromEnvironment('SPIKE');

/// Route table (docs/07 — navigation map).
///
/// `/home`, `/music` and `/settings` render inside [AppShell] (left rail).
/// `/player` is standalone: the video player never shows the rail.
/// `/spike` is debug-only for P0-04 engine verification.
GoRouter createRouter() {
  return GoRouter(
    initialLocation: kDebugMode && _startOnSpike ? '/spike' : '/home',
    routes: [
      ShellRoute(
        builder: (context, state, child) =>
            AppShell(currentPath: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const HomeScreen(),
            routes: [
              // Everything played, behind Watch home's History (V-09).
              GoRoute(
                path: 'history',
                builder: (context, state) => const HistoryScreen(),
              ),
            ],
          ),
          // The video library (V-07): one grid per shelf.
          for (final shelf in VideoShelf.values)
            GoRoute(
              path: shelf.path,
              builder: (context, state) => VideoShelfPage(shelf: shelf),
            ),
          // Shows and each show's page (V-08).
          GoRoute(
            path: '/videos/shows',
            builder: (context, state) => const ShowsPage(),
            routes: [
              GoRoute(
                path: ':title',
                builder: (context, state) =>
                    ShowPage(title: state.pathParameters['title']!),
              ),
            ],
          ),
          GoRoute(
            path: '/music',
            builder: (context, state) => const MusicScreen(),
            routes: [
              GoRoute(
                path: 'album/:id',
                builder: (context, state) => AlbumPage(
                  albumId: int.tryParse(state.pathParameters['id']!) ?? -1,
                ),
              ),
              GoRoute(
                path: 'playlist/:id',
                builder: (context, state) => PlaylistPage(
                  playlistId: int.tryParse(state.pathParameters['id']!) ?? -1,
                ),
              ),
              GoRoute(
                path: 'queue',
                builder: (context, state) => const QueueScreen(),
              ),
              GoRoute(
                path: 'artist/:id',
                builder: (context, state) => ArtistPage(
                  artistId: int.tryParse(state.pathParameters['id']!) ?? -1,
                ),
              ),
            ],
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const SettingsScreen(),
            routes: [
              // One address per section (D-08), e.g. /settings/playback.
              GoRoute(
                path: ':section',
                builder: (context, state) => SettingsScreen(
                  page: SettingsPage.from(state.pathParameters['section']),
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/player',
        // The player is dark in every theme mode (P8-07).
        builder: (context, state) =>
            Theme(data: lumeTheme(), child: const PlayerScreen()),
      ),
      if (kDebugMode)
        GoRoute(
          path: '/spike',
          builder: (context, state) => const SpikeScreen(),
        ),
    ],
  );
}
