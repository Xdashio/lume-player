import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/widgets/lume_select.dart';
import 'package:material_ui/material_ui.dart';

/// docs/06 — Select (UX-10): the field shows the value, opens a Lume menu
/// with a check beside it, and shows a placeholder for a value off the list.
void main() {
  Future<List<String>> pump(
    WidgetTester tester, {
    required String selected,
  }) async {
    final picked = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: lumeTheme(),
        home: Scaffold(
          body: Center(
            child: LumeSelect<String>(
              key: const Key('select'),
              values: const ['Flat', 'Rock', 'Jazz'],
              label: (v) => v,
              selected: selected,
              placeholder: 'Custom',
              onChanged: picked.add,
            ),
          ),
        ),
      ),
    );
    return picked;
  }

  testWidgets('shows the value and picks from the menu', (tester) async {
    final picked = await pump(tester, selected: 'Flat');
    expect(find.text('Flat'), findsOneWidget);
    expect(find.text('Rock'), findsNothing);

    await tester.tap(find.byKey(const Key('select')));
    await tester.pumpAndSettle();
    expect(find.text('Rock'), findsOneWidget);
    await tester.tap(find.text('Rock'));
    await tester.pumpAndSettle();

    expect(picked, ['Rock']);
    expect(find.text('Jazz'), findsNothing);
  });

  testWidgets('the menu is as wide as a fixed-width field', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: lumeTheme(),
        home: Scaffold(
          body: Center(
            child: LumeSelect<String>(
              key: const Key('select'),
              values: const ['1×', '2×'],
              label: (v) => v,
              selected: '1×',
              width: 160,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('select')));
    await tester.pumpAndSettle();
    final item = tester.getRect(
      find.ancestor(of: find.text('2×'), matching: find.byType(MenuItemButton)),
    );
    // 160 less the panel's padding on each side.
    expect(item.width, 152);
  });

  testWidgets('a value off the list shows the placeholder', (tester) async {
    await pump(tester, selected: 'Mine');
    expect(find.text('Custom'), findsOneWidget);
  });
}
