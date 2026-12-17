import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/videos/presentation/library_grid.dart';
import 'package:lume/features/videos/presentation/video_shelf_page.dart';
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
    dir = Directory.systemTemp.createTempSync('lume_shelf_');
    router = GoRouter(
      initialLocation: '/videos/movies',
      routes: [
        for (final shelf in VideoShelf.values)
          GoRoute(
            path: shelf.path,
            builder: (_, _) => Scaffold(body: VideoShelfPage(shelf: shelf)),
          ),
        GoRoute(
          path: '/settings/library',
          builder: (_, _) => const Text('library settings'),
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
    Future<void> item(String rel, String kind, String title, {int? year}) {
      final file = File(p.join(dir.path, rel))..createSync(recursive: true);
      return db
          .into(db.videoItems)
          .insert(
            VideoItemsCompanion.insert(
              path: file.path,
              folderId: folder,
              mediaKey: 'key-$title',
              size: 1,
              mtime: 1,
              kind: kind,
              title: title,
              year: Value(year),
            ),
          );
    }

    await item('Movies/Arrival (2016).mkv', 'movie', 'Arrival', year: 2016);
    await item('Movies/Columbus (2017).mkv', 'movie', 'Columbus', year: 2017);
    await item('Movies/Paterson (2016).mkv', 'movie', 'Paterson', year: 2016);
    await item('Other/beach.mp4', 'other', 'beach');
    await item('Shows/S/S01E01.mkv', 'episode', 'S');
    final history = MediaHistoryService(db);
    Future<void> played(String title, {required bool done}) => db
        .into(db.mediaFiles)
        .insert(
          MediaFilesCompanion.insert(
            mediaKey: 'key-$title',
            path: p.join(dir.path, 'Movies', '$title.mkv'),
            size: 1,
            kind: 'video',
            durationMs: const Value(6000000),
            lastPositionMs: Value(done ? 0 : 1200000),
            completed: Value(done),
            lastPlayedAt: Value(DateTime(2026, 12, 10)),
          ),
        );
    await played('Columbus', done: false);
    await played('Paterson', done: true);
    expect(history, isNotNull);
  });

  testWidgets('with no video folders, Movies points to Settings', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byKey(const Key('library-no-folders')), findsOneWidget);
    await tester.tap(find.byKey(const Key('library-add-folder')));
    await tester.pumpAndSettle();
    expect(find.text('library settings'), findsOneWidget);
    await close(tester);
  });

  testWidgets('Movies shows only films, with a summary, filters and sort', (
    tester,
  ) async {
    await seed(tester);
    await pump(tester);

    expect(find.byType(LibraryCard), findsNWidgets(3));
    expect(find.text('beach'), findsNothing);
    final summary = tester.widget<Text>(
      find.byKey(const Key('library-summary')),
    );
    expect(summary.data, startsWith('3 films in '));
    expect(summary.data, endsWith('Movies · 1 in progress'));

    // Paterson is watched: a check before its title.
    expect(find.byKey(const Key('library-watched')), findsOneWidget);

    await tester.tap(find.text('Not watched'));
    await tester.pumpAndSettle();
    expect(find.byType(LibraryCard), findsOneWidget);
    expect(find.text('Arrival'), findsWidgets);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('library-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Title').last);
    await tester.pumpAndSettle();
    final titles = tester
        .widgetList<LibraryCard>(find.byType(LibraryCard))
        .map((c) => c.video.title);
    expect(titles, ['Arrival', 'Columbus', 'Paterson']);
    await close(tester);
  });

  testWidgets('a film never played can be marked watched from its menu', (
    tester,
  ) async {
    await seed(tester);
    await pump(tester);

    final arrival = find.widgetWithText(LibraryCard, 'Arrival').first;
    await tester.tap(arrival, buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    // Never played: nothing to take off History.
    expect(find.byKey(const ValueKey('video-remove')), findsNothing);
    await tester.tap(find.text('Mark as watched'));
    await settle(tester);

    final row = await tester.runAsync(
      () => db.mediaDao.getByKey('key-Arrival'),
    );
    expect(row!.completed, isTrue);
    expect(row.lastPlayedAt, isNull);
    expect(
      find.descendant(
        of: arrival,
        matching: find.byKey(const Key('library-watched')),
      ),
      findsOneWidget,
    );
    await close(tester);
  });

  testWidgets('Other videos shows the clips with their folder', (tester) async {
    await seed(tester);
    router.go('/videos/other');
    await pump(tester);

    expect(find.byType(LibraryCard), findsOneWidget);
    expect(find.text('Other · '), findsNothing);
    expect(find.text('Other'), findsOneWidget);
    await close(tester);
  });
}
