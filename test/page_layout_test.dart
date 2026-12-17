import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  void setSize(WidgetTester tester, double width) {
    tester.view
      ..physicalSize = Size(width, 900)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Widget app(Widget body) => MaterialApp(
    theme: lumeTheme(),
    home: Scaffold(body: body),
  );

  const content = Key('content');
  const fill = SizedBox(key: content, width: double.infinity, height: 10);

  group('PageFrame (D-03)', () {
    for (final width in [900.0, 1920.0, 2560.0]) {
      testWidgets('at $width the page is left-aligned and not capped', (
        tester,
      ) async {
        setSize(tester, width);
        await tester.pumpWidget(app(const PageFrame(child: fill)));
        final box = tester.getRect(find.byKey(content));
        expect(box.left, LumeLayout.gutter);
        expect(box.right, width - LumeLayout.gutter);
        expect(box.top, LumeLayout.pagePadding.top);
      });
    }

    testWidgets('a sub-page has less space on top', (tester) async {
      setSize(tester, 900);
      await tester.pumpWidget(app(const PageFrame(subPage: true, child: fill)));
      expect(
        tester.getRect(find.byKey(content)).top,
        LumeLayout.subPagePadding.top,
      );
    });
  });

  testWidgets('reading text stops at 680 against the left edge', (
    tester,
  ) async {
    setSize(tester, 1920);
    await tester.pumpWidget(
      app(const PageFrame(child: ReadingWidth(child: fill))),
    );
    final box = tester.getRect(find.byKey(content));
    expect(box.width, LumeLayout.readingMaxWidth);
    expect(box.left, LumeLayout.gutter);
  });

  testWidgets('PageHeader puts the title after the back arrow', (tester) async {
    setSize(tester, 900);
    await tester.pumpWidget(
      app(
        const PageHeader(
          title: 'Queue',
          leading: SizedBox(key: Key('back'), width: 36, height: 36),
          actions: [SizedBox(key: Key('act'), width: 36, height: 36)],
        ),
      ),
    );
    final back = tester.getRect(find.byKey(const Key('back')));
    final title = tester.getRect(find.text('Queue'));
    final act = tester.getRect(find.byKey(const Key('act')));
    expect(title.left, back.right + LumeSpacing.sm);
    expect(act.right, 900);
    expect(
      tester.getSize(find.byType(PageHeader)).height,
      LumeLayout.headerHeight,
    );
  });
}
