import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  void setSize(WidgetTester tester, double width) {
    tester.view
      ..physicalSize = Size(width, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget app(Widget home) => MaterialApp(
    theme: lumeTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );

  group('PageFrame', () {
    const content = Key('content');

    testWidgets('a wide window centers the content at the max width', (
      tester,
    ) async {
      setSize(tester, 1920);
      await tester.pumpWidget(
        app(
          const Scaffold(
            body: PageFrame(
              child: SizedBox(key: content, width: double.infinity, height: 10),
            ),
          ),
        ),
      );
      final box = tester.getRect(find.byKey(content));
      expect(box.width, LumeLayout.contentMaxWidth);
      expect(box.center.dx, closeTo(1920 / 2, 0.5));
      expect(box.top, LumeLayout.pagePadding.top);
    });

    testWidgets('a narrow window keeps the page padding on both sides', (
      tester,
    ) async {
      setSize(tester, 900);
      await tester.pumpWidget(
        app(
          const Scaffold(
            body: PageFrame(
              child: SizedBox(key: content, width: double.infinity, height: 10),
            ),
          ),
        ),
      );
      final box = tester.getRect(find.byKey(content));
      expect(box.left, LumeLayout.pagePadding.left);
      expect(box.right, 900 - LumeLayout.pagePadding.right);
    });

    testWidgets('a sub-page has less space on top', (tester) async {
      setSize(tester, 900);
      await tester.pumpWidget(
        app(
          const Scaffold(
            body: PageFrame(
              subPage: true,
              child: SizedBox(key: content, width: double.infinity, height: 10),
            ),
          ),
        ),
      );
      expect(
        tester.getRect(find.byKey(content)).top,
        LumeLayout.subPagePadding.top,
      );
    });
  });

  testWidgets('PageHeader is one header height with title and actions', (
    tester,
  ) async {
    setSize(tester, 900);
    await tester.pumpWidget(
      app(
        const Scaffold(
          body: PageHeader(
            title: 'Music',
            leading: Icon(Icons.arrow_back, key: Key('back')),
            actions: [Icon(Icons.add, key: Key('action'))],
          ),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(PageHeader)).height,
      LumeLayout.headerHeight,
    );
    expect(find.text('Music'), findsOneWidget);
    expect(
      tester.getRect(find.byKey(const Key('back'))).left,
      lessThan(tester.getRect(find.text('Music')).left),
    );
    expect(
      tester.getRect(find.byKey(const Key('action'))).right,
      closeTo(900, 0.5),
    );
  });

  group('Settings', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase.forTesting());

    Future<void> pump(WidgetTester tester, double width) async {
      setSize(tester, width);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [appDatabaseProvider.overrideWithValue(db)],
          child: app(const SettingsScreen()),
        ),
      );
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    }

    testWidgets('a wide window shows Music and Accounts side by side', (
      tester,
    ) async {
      await pump(tester, 1920);
      final music = tester.getRect(find.text('MUSIC'));
      final accounts = tester.getRect(find.text('ACCOUNTS'));
      expect(music.top, accounts.top);
      expect(accounts.left, greaterThan(music.left));
      await close(tester);
    });

    testWidgets('a narrow window shows one column with the title aligned', (
      tester,
    ) async {
      await pump(tester, 900);
      final title = tester.getRect(find.text('Settings'));
      final music = tester.getRect(find.text('MUSIC'));
      final accounts = tester.getRect(find.text('ACCOUNTS'));
      expect(accounts.top, greaterThan(music.top));
      expect(music.left, accounts.left);
      expect(title.left, music.left);
      // Centered column no wider than one Settings column.
      expect(music.left, (900 - LumeLayout.settingsColumn) / 2);
      await close(tester);
    });
  });
}
