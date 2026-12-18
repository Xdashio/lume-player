import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/videos/presentation/show_page.dart';
import 'package:lume/features/videos/presentation/shows_page.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:lume/services/video_library.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

void main() {
  late AppDatabase db;
  late Directory dir;
  late GoRouter router;

  setUp(() {
    db = AppDatabase.forTesting();
    dir = Directory.systemTemp.createTempSync('lume_shows_');
    router = GoRouter(
      initialLocation: '/videos/shows',
      routes: [
        GoRoute(
          path: '/videos/shows',
          builder: (_, _) => const Scaffold(body: ShowsPage()),
          routes: [
            GoRoute(
              path: ':title',
              builder: (_, state) => Scaffold(
                body: ShowPage(title: state.pathParameters['title']!),
              ),
            ),
          ],
        ),
      ],
    );
  });

  tearDown(() {
    router.dispose();
    dir.deleteSync(recursive: true);
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1366, 768);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          thumbnailsDirProvider.overrideWith((ref) async => dir),
          videoScanningProvider.overrideWith((ref) => Stream.value(false)),
        ],
        child: MaterialApp.router(
          theme: lumeTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
    await tester.runAsync(db.close);
  }

  Future<void> seed(WidgetTester tester) => tester.runAsync(() async {
    final folder = await db
        .into(db.videoFolders)
        .insert(VideoFoldersCompanion.insert(path: dir.path));
    Future<void> episode(String show, int season, int number) {
      final file = File(p.join(dir.path, show, 'S${season}E$number.mkv'))
        ..createSync(recursive: true);
      return db
          .into(db.videoItems)
          .insert(
            VideoItemsCompanion.insert(
              path: file.path,
              folderId: folder,
              mediaKey: 'key-$show-$season-$number',
              size: 1,
              mtime: 1,
              kind: 'episode',
              title: show,
              season: Value(season),
              episode: Value(number),
            ),
          );
    }

    await episode('Harbor Lights', 1, 1);
    await episode('Harbor Lights', 1, 2);
    await episode('Harbor Lights', 2, 1);
    await episode('Long Rains', 1, 1);
    await db
        .into(db.mediaFiles)
        .insert(
          MediaFilesCompanion.insert(
            mediaKey: 'key-Harbor Lights-1-1',
            path: p.join(dir.path, 'Harbor Lights', 'S1E1.mkv'),
            size: 1,
            kind: 'video',
            durationMs: const Value(2700000),
            completed: const Value(true),
            lastPlayedAt: Value(DateTime(2026, 12, 10)),
          ),
        );
  });

  testWidgets('Shows lists each show with its progress and next episode', (
    tester,
  ) async {
    await seed(tester);
    await pump(tester);

    expect(find.byType(ShowCard), findsNWidgets(2));
    expect(
      tester.widget<Text>(find.byKey(const Key('library-summary'))).data,
      startsWith('2 shows in '),
    );
    expect(find.text('2 seasons · 1 of 3 watched'), findsOneWidget);
    expect(find.text('Next: S1 E2'), findsOneWidget);
    expect(find.text('1 episode'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a show page lists seasons and offers the next episode', (
    tester,
  ) async {
    await seed(tester);
    await pump(tester);

    await tester.tap(find.text('Harbor Lights').first);
    await settle(tester);

    expect(router.state.uri.path, '/videos/shows/Harbor%20Lights');
    expect(find.text('Season 1'), findsOneWidget);
    expect(find.text('Season 2'), findsOneWidget);
    expect(find.byType(EpisodeRow), findsNWidgets(3));
    expect(find.text('Play S1 E2'), findsOneWidget);
    expect(find.text('Up next'), findsOneWidget);
    expect(find.text('Watched'), findsOneWidget);
    await close(tester);
  });

  testWidgets('a show that is gone says so', (tester) async {
    router.go('/videos/shows/Nothing');
    await pump(tester);

    expect(find.byKey(const Key('show-gone')), findsOneWidget);
    await close(tester);
  });
}
