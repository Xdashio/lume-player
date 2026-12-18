import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/songs_table.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

import 'support/music_seed.dart';

void main() {
  group('fitSongsTable', () {
    test('leaves the columns alone when Title has room', () {
      expect(
        fitSongsTable(defaultSongsTableLayout, 1200),
        defaultSongsTableLayout,
      );
    });

    test('shares a wide window with Artist and Album (UX-06)', () {
      // 1920 wide less the sidebar and page padding.
      final wide = fitSongsTable(defaultSongsTableLayout, 1624);
      expect(wide.artist, greaterThan(LumeSongsTable.artistWidth + 100));
      expect(wide.album, greaterThan(LumeSongsTable.albumWidth + 100));
      expect(
        wide.artist - LumeSongsTable.artistWidth,
        closeTo(wide.album - LumeSongsTable.albumWidth, 0.01),
      );
    });

    test('shrinks Artist and Album together on a narrow window', () {
      final fitted = fitSongsTable(defaultSongsTableLayout, 600);
      expect(fitted.artist, lessThan(LumeSongsTable.artistWidth));
      expect(fitted.album, lessThan(LumeSongsTable.albumWidth));
      expect(
        fitted.artist / fitted.album,
        closeTo(LumeSongsTable.artistWidth / LumeSongsTable.albumWidth, 0.01),
      );
      // Never under the floor, however narrow.
      final tiny = fitSongsTable(defaultSongsTableLayout, 300);
      expect(tiny.artist, LumeSongsTable.minFitted);
      expect(tiny.album, LumeSongsTable.minFitted);
    });
  });

  group('the Songs table', () {
    late AppDatabase db;
    late GoRouter router;

    setUp(() => db = AppDatabase.forTesting());

    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }

    Future<ProviderContainer> pumpApp(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(1280, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => seedLibrary(db));
      router = createRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            playerEngineProvider.overrideWithValue(FakeEngine()),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
          ],
          child: LumeApp(router: router),
        ),
      );
      await settle(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(AppShell)),
      );
      container.read(musicTabProvider.notifier).select(0);
      router.go('/music');
      await settle(tester);
      return container;
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    }

    List<String> titles(WidgetTester tester) => [
      for (final row in tester.widgetList<TrackRow>(find.byType(TrackRow)))
        row.track.title,
    ];

    testWidgets('Artist has its own column, in regular weight', (tester) async {
      await pumpApp(tester);
      expect(find.byKey(const Key('songs-sort-artist')), findsOneWidget);
      // Amber sorts first, so the first Ada North is on its row.
      final amber = tester.getRect(find.text('Amber'));
      final artist = tester.getRect(find.text('Ada North').first);
      // Beside the title, on the same line.
      expect(artist.left, greaterThan(amber.right));
      expect(artist.center.dy, closeTo(amber.center.dy, 1));
      final style = tester.widget<Text>(find.text('Ada North').first).style!;
      expect(style.fontWeight, LumeType.body.fontWeight);
      await close(tester);
    });

    testWidgets('a heading sorts, and again flips it', (tester) async {
      await pumpApp(tester);
      expect(titles(tester).first, 'Amber');
      await tester.tap(find.byKey(const Key('songs-sort-artist')));
      await settle(tester);
      expect(titles(tester).take(3), ['Blue Hour', 'Amber', 'Coastline']);
      await tester.tap(find.byKey(const Key('songs-sort-artist')));
      await settle(tester);
      expect(titles(tester).first, isNot('Blue Hour'));
      expect(titles(tester).take(2).toSet(), {'Driftwood', 'echo'});
      await close(tester);
    });

    testWidgets('dragging a column edge resizes it, and it is kept', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      final before = tester.getRect(find.text('Ada North').first).left;
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('songs-resize-artist'))),
      );
      // Past the drag slop first, then the 40 px that count.
      await gesture.moveBy(const Offset(-30, 0));
      await tester.pump();
      final mid = container.read(songsTableProvider).artist;
      await gesture.moveBy(const Offset(-40, 0));
      await tester.pump();
      await gesture.up();
      await settle(tester);
      final grown = container.read(songsTableProvider).artist;
      expect(grown, mid + 40);
      expect(grown, greaterThan(LumeSongsTable.artistWidth));
      // The column starts further left: it grew toward the drag.
      expect(
        tester.getRect(find.text('Ada North').first).left,
        closeTo(before - (grown - LumeSongsTable.artistWidth), 1),
      );
      final saved = await tester.runAsync(
        () => db.settingsDao.getRawValue(SettingKeys.uiSongsTable),
      );
      expect(saved, contains('"artist":${grown.toStringAsFixed(1)}'));
      await close(tester);
    });

    testWidgets('compact rows from the menu, kept for next time', (
      tester,
    ) async {
      final container = await pumpApp(tester);
      final comfortable = tester.getSize(find.byType(TrackRow).first).height;
      expect(comfortable, LumeSongsTable.rowComfortable);

      await tester.tap(find.byTooltip('View options'));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('songs-compact')));
      await settle(tester);
      expect(container.read(songsTableProvider).compact, isTrue);
      expect(
        tester.getSize(find.byType(TrackRow).first).height,
        LumeSongsTable.rowCompact,
      );

      // A fresh controller reads it back.
      final fresh = ProviderContainer(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
      );
      addTearDown(fresh.dispose);
      fresh.read(songsTableProvider);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      expect(fresh.read(songsTableProvider).compact, isTrue);
      await close(tester);
    });
  });
}
