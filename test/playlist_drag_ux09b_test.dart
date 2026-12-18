import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

import 'support/music_seed.dart';

/// UX-09b: songs drag out of a song list onto a sidebar playlist.
void main() {
  late AppDatabase db;
  late int playlist;

  setUp(() async {
    db = AppDatabase.forTesting();
    await seedLibrary(db);
    playlist = await db.playlistDao.createPlaylist('Road trip', DateTime(2026));
  });

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
    }
  }

  Future<void> pumpSongs(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1366, 768)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = createRouter();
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
    final shell = tester.element(find.byType(AppShell));
    ProviderScope.containerOf(shell).read(musicTabProvider.notifier).select(0);
    GoRouter.of(shell).go('/music');
    await settle(tester);
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
    await tester.runAsync(db.close);
  }

  Finder row(String title) => find.widgetWithText(TrackRow, title);

  Future<void> dragOnto(WidgetTester tester, Finder from, Finder to) async {
    final mouse = await tester.startGesture(
      tester.getCenter(from),
      kind: PointerDeviceKind.mouse,
    );
    await mouse.moveBy(const Offset(30, 0));
    await tester.pump();
    await mouse.moveTo(tester.getCenter(to));
    await tester.pump();
    await mouse.up();
    await settle(tester);
  }

  Future<List<String>> titles(WidgetTester tester) async => [
    for (final item in (await tester.runAsync(
      () => db.playlistDao.playlistTracks(playlist),
    ))!)
      item.track.title,
  ];

  final sidebarRow = find.byKey(const ValueKey('sidebar-drop-1'));

  testWidgets('dropping a song on a sidebar playlist adds it', (tester) async {
    await pumpSongs(tester);
    expect(playlist, 1);
    await dragOnto(tester, row('Amber'), sidebarRow);
    expect(await titles(tester), ['Amber']);
    expect(find.text('Added Amber to Road trip'), findsOneWidget);
    await close(tester);
  });

  testWidgets('dragging one of several picked songs takes them all', (
    tester,
  ) async {
    await pumpSongs(tester);
    await tester.tap(row('Amber'));
    await tester.pump(kDoubleTapTimeout);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(row('echo'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump(kDoubleTapTimeout);

    await dragOnto(tester, row('echo'), sidebarRow);
    expect((await titles(tester))..sort(), ['Amber', 'echo']);
    await close(tester);
  });

  testWidgets('a plain click on a picked song still picks just that one', (
    tester,
  ) async {
    await pumpSongs(tester);
    await tester.tap(row('Amber'));
    await tester.pump(kDoubleTapTimeout);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.tap(row('echo'));
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump(kDoubleTapTimeout);
    await tester.tap(row('echo'));
    await tester.pump(kDoubleTapTimeout);

    await tester.tap(row('echo'), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    expect(find.text('Play 2 songs'), findsNothing);
    expect(find.text('Play next'), findsOneWidget);
    await close(tester);
  });
}
