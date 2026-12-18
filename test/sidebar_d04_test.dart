import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/core/shell/sidebar.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting());

  Future<ProviderContainer> pumpApp(WidgetTester tester, double width) async {
    tester.view
      ..physicalSize = Size(width, 800)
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
    return ProviderScope.containerOf(tester.element(find.byType(AppShell)));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
    await tester.runAsync(db.close);
  }

  double sidebarWidth(WidgetTester tester) =>
      tester.getSize(find.byType(Sidebar)).width;

  testWidgets('opens at 232 with Watch, Listen and Playlists', (tester) async {
    await pumpApp(tester, 1280);
    expect(sidebarWidth(tester), LumeSidebar.width);
    for (final text in ['WATCH', 'LISTEN', 'PLAYLISTS', 'Home', 'Songs']) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await close(tester);
  });

  testWidgets('Albums picks the Music section and marks itself', (
    tester,
  ) async {
    final container = await pumpApp(tester, 1280);
    await tester.tap(find.text('Albums'));
    await settle(tester);
    expect(container.read(musicTabProvider), 1);
    final albums = tester.widget<Text>(find.text('Albums').first);
    expect(albums.style?.fontWeight, FontWeight.w700);
    await close(tester);
  });

  testWidgets('the edge resizes between 200 and 320 and remembers it', (
    tester,
  ) async {
    final container = await pumpApp(tester, 1280);
    final edge = find.byKey(const Key('sidebar-resize'));
    await tester.drag(edge, const Offset(300, 0));
    await settle(tester);
    expect(sidebarWidth(tester), LumeSidebar.maxWidth);
    expect(
      container.read(appSettingsControllerProvider).value?.sidebarWidth,
      LumeSidebar.maxWidth,
    );

    await tester.drag(edge, const Offset(-400, 0));
    await settle(tester);
    expect(sidebarWidth(tester), LumeSidebar.minWidth);
    await close(tester);
  });

  testWidgets('the toggle collapses it to 64 and keeps that', (tester) async {
    final container = await pumpApp(tester, 1280);
    await tester.tap(find.byKey(const Key('sidebar-toggle')));
    await settle(tester);
    expect(sidebarWidth(tester), LumeSidebar.collapsedWidth);
    expect(
      container.read(appSettingsControllerProvider).value?.sidebarCollapsed,
      isTrue,
    );
    expect(find.byTooltip('Songs'), findsOneWidget);
    await close(tester);
  });

  testWidgets('collapsed, it keeps Playlists and New playlist (UX-09)', (
    tester,
  ) async {
    final container = await pumpApp(tester, 1280);
    await tester.tap(find.byKey(const Key('sidebar-toggle')));
    await settle(tester);
    expect(find.byKey(const Key('sidebar-new-playlist')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sidebar-playlists')));
    await settle(tester);
    expect(container.read(musicTabProvider), 3);
    await close(tester);
  });

  test('a collapsed tooltip sits beside its icon, not over the page', () {
    final at = tooltipBeside(
      const TooltipPositionContext(
        target: Offset(32, 300),
        targetSize: Size(44, 44),
        tooltipSize: Size(80, 24),
        verticalOffset: 0,
        overlaySize: Size(1366, 768),
      ),
    );
    expect(at, const Offset(32 + 22 + LumeSpacing.sm, 288));
  });

  testWidgets('a narrow window starts collapsed; the toggle opens it', (
    tester,
  ) async {
    await pumpApp(tester, 900);
    expect(sidebarWidth(tester), LumeSidebar.collapsedWidth);
    await tester.tap(find.byKey(const Key('sidebar-toggle')));
    await settle(tester);
    expect(sidebarWidth(tester), LumeSidebar.width);
    await close(tester);
  });
}

/// Settings writes go to the database on real I/O.
Future<void> settle(WidgetTester tester) async {
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}
