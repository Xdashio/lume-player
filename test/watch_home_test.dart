import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/presentation/history_list.dart';
import 'package:lume/features/home/presentation/recent_videos.dart';
import 'package:lume/features/videos/application/library_videos.dart';
import 'package:lume/features/videos/application/shows.dart';
import 'package:lume/features/videos/application/watch_home.dart';
import 'package:lume/features/videos/presentation/library_grid.dart';
import 'package:lume/features/videos/presentation/watch_home.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'shows_test.dart' show ep;

var _id = 1000;

LibraryVideo film(String title, {DateTime? added, DateTime? played}) {
  final path = '/v/$title.mkv';
  return LibraryVideo(
    item: VideoItem(
      id: _id++,
      path: path,
      folderId: 1,
      mediaKey: path,
      size: 1,
      mtime: 1,
      kind: 'movie',
      title: title,
      addedAt: added ?? DateTime(2026),
    ),
    video: RecentVideo(
      mediaKey: path,
      path: path,
      title: title,
      position: Duration.zero,
      duration: Duration.zero,
      completed: false,
      lastPlayed: played,
    ),
  );
}

void main() {
  test('next episode: one per started show, not the half-watched one', () {
    final shows = groupShows([
      ep('A', 1, 1, done: true, played: DateTime(2026, 12, 2)),
      ep('A', 1, 2),
      ep('B', 1, 1, done: true, played: DateTime(2026, 12, 5)),
      ep('B', 2, 1),
      ep(
        'C',
        1,
        1,
        position: const Duration(minutes: 3),
        played: DateTime(2026, 12, 6),
      ),
      ep('C', 1, 2),
      ep('D', 1, 1),
    ]);
    final next = nextEpisodes(shows);
    expect([for (final n in next) n.show.title], ['B', 'A']);
    expect(next.first.newSeason, isTrue);
    expect(
      (next.first.episode.item.season, next.first.episode.item.episode),
      (2, 1),
    );
    expect(next.last.newSeason, isFalse);
  });

  test('added lately: newest first, a new show once by its first episode', () {
    final added = addedLately([
      film('Old', added: DateTime(2026, 11, 2)),
      film('New', added: DateTime(2026, 12, 9)),
      film(
        'Seen',
        added: DateTime(2026, 12, 10),
        played: DateTime(2026, 12, 11),
      ),
      ep('Fresh', 1, 2, added: DateTime(2026, 12, 8)),
      ep('Fresh', 1, 1, added: DateTime(2026, 12, 3)),
      ep('Started', 1, 1, done: true, played: DateTime(2026, 12, 4)),
      ep('Started', 1, 2, added: DateTime(2026, 12, 12)),
    ]);
    expect([for (final v in added) v.title], ['New', 'Fresh', 'Old']);
    expect(added[1].item.episode, 1);
  });

  testWidgets('Watch home shows the three rows and links to History', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final library = [
      ep('Harbor Lights', 1, 1, done: true, played: DateTime(2026, 12, 2)),
      ep('Harbor Lights', 1, 2),
      film('Glasshouse', added: DateTime(2026, 12, 9)),
    ];
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, _) => Scaffold(
            body: WatchHome(
              videos: [
                RecentVideo(
                  mediaKey: 'arrival',
                  path: '/v/Arrival (2016).mkv',
                  title: 'Arrival (2016)',
                  position: const Duration(minutes: 30),
                  duration: const Duration(minutes: 116),
                  completed: false,
                  lastPlayed: DateTime(2026, 12, 12),
                ),
              ],
              library: library,
            ),
          ),
          routes: [
            GoRoute(
              path: 'history',
              builder: (_, _) => const Scaffold(body: Text('history page')),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          theme: lumeTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Watch'), findsOneWidget);
    expect(find.byKey(const Key('watch-continue')), findsOneWidget);
    expect(find.text('Arrival'), findsOneWidget);
    expect(find.byKey(const Key('watch-next')), findsOneWidget);
    expect(find.text('S1 E2 · New episode'), findsOneWidget);
    expect(find.byKey(const Key('watch-added')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('watch-added')),
        matching: find.byType(LibraryCard),
      ),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(find.byKey(const Key('watch-continue'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('watch-next'))).dy),
    );

    await tester.tap(find.byKey(const Key('watch-history')));
    await tester.pumpAndSettle();
    expect(find.text('history page'), findsOneWidget);
  });

  testWidgets('with nothing new or unfinished it says so', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: lumeTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: WatchHome(
              videos: const [],
              library: [
                ep('Done', 1, 1, done: true, played: DateTime(2026, 12, 2)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('watch-caught-up')), findsOneWidget);
  });

  testWidgets('the History page is the list alone, under its own title', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: lumeTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: RecentVideos(
              historyOnly: true,
              now: DateTime(2026, 12, 12, 20),
              videos: [
                RecentVideo(
                  mediaKey: 'arrival',
                  path: '/v/Arrival (2016).mkv',
                  title: 'Arrival (2016)',
                  position: const Duration(minutes: 30),
                  duration: const Duration(minutes: 116),
                  completed: false,
                  lastPlayed: DateTime(2026, 12, 12, 18),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('History'), findsOneWidget);
    expect(find.text('Continue watching'), findsNothing);
    expect(find.byType(RecentVideoCard), findsNothing);
    expect(find.byType(HistoryRow), findsOneWidget);
  });
}
