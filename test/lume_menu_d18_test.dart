import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:material_ui/material_ui.dart';

/// D-18: one menu, and a submenu that holds while the pointer heads for
/// it across other items (the safe triangle).
void main() {
  group('insideSafeTriangle', () {
    const submenu = Rect.fromLTRB(220, 20, 420, 280);

    test('a point heading for the submenu is inside', () {
      expect(
        insideSafeTriangle(
          apex: const Offset(120, 40),
          point: const Offset(140, 60),
          submenu: submenu,
        ),
        isTrue,
      );
    });

    test('a point heading away from it is not', () {
      expect(
        insideSafeTriangle(
          apex: const Offset(120, 40),
          point: const Offset(110, 60),
          submenu: submenu,
        ),
        isFalse,
      );
      expect(
        insideSafeTriangle(
          apex: const Offset(200, 40),
          point: const Offset(200, 300),
          submenu: submenu,
        ),
        isFalse,
      );
    });

    test('works for a submenu that opens to the left', () {
      const left = Rect.fromLTRB(0, 20, 100, 280);
      expect(
        insideSafeTriangle(
          apex: const Offset(200, 40),
          point: const Offset(180, 60),
          submenu: left,
        ),
        isTrue,
      );
    });
  });

  group('LumeMenu', () {
    late MenuController controller;
    late List<String> picked;

    Future<void> pump(WidgetTester tester) async {
      controller = MenuController();
      picked = [];
      LumeMenuItem item(String id) =>
          LumeMenuItem(id: id, label: id, onSelected: () => picked.add(id));
      await tester.pumpWidget(
        MaterialApp(
          theme: lumeTheme(),
          home: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: LumeMenu(
                controller: controller,
                entries: [
                  LumeSubmenu(
                    id: 'A',
                    label: 'Speed',
                    children: [for (var i = 0; i < 8; i++) item('a$i')],
                  ),
                  LumeSubmenu(id: 'B', label: 'Audio', children: [item('b0')]),
                  const LumeMenuDivider(),
                  item('C'),
                ],
                child: const SizedBox(width: 10, height: 10),
              ),
            ),
          ),
        ),
      );
      controller.open(position: const Offset(20, 20));
      await tester.pumpAndSettle();
    }

    Future<TestGesture> mouseOn(WidgetTester tester, Finder target) async {
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      final center = tester.getCenter(target);
      await mouse.addPointer(location: center - const Offset(0, 4));
      await mouse.moveTo(center);
      await tester.pump();
      return mouse;
    }

    /// Moves in [steps] even steps, a little time apart, as a hand does.
    Future<void> glide(
      WidgetTester tester,
      TestGesture mouse,
      Offset from,
      Offset to, {
      int steps = 24,
    }) async {
      for (var i = 1; i <= steps; i++) {
        await mouse.moveTo(Offset.lerp(from, to, i / steps)!);
        await tester.pump(const Duration(milliseconds: 12));
      }
    }

    final a = find.byKey(const ValueKey('A'));
    final b = find.byKey(const ValueKey('B'));
    final c = find.byKey(const ValueKey('C'));

    testWidgets('hovering a submenu opens it, with no ring', (tester) async {
      await pump(tester);
      await mouseOn(tester, a);
      await tester.pumpAndSettle();
      expect(find.text('a0'), findsOneWidget);
      final style = tester
          .widget<SubmenuButton>(find.byKey(const ValueKey('A')))
          .style!;
      expect(style.side!.resolve({WidgetState.focused}), BorderSide.none);
    });

    testWidgets('a diagonal path across other items keeps the submenu open', (
      tester,
    ) async {
      await pump(tester);
      final start = tester.getCenter(a);
      final mouse = await mouseOn(tester, a);
      await tester.pumpAndSettle();
      final target = tester.getCenter(find.byKey(const ValueKey('a7')));
      // The straight line from Speed to its last item runs over Audio
      // and the plain item below it.
      final path = [
        for (var i = 1; i <= 24; i++) Offset.lerp(start, target, i / 24)!,
      ];
      expect(path.any((p) => tester.getRect(b).contains(p)), isTrue);
      expect(path.any((p) => tester.getRect(c).contains(p)), isTrue);

      for (final point in path) {
        await mouse.moveTo(point);
        await tester.pump(const Duration(milliseconds: 12));
        expect(find.text('a7'), findsOneWidget, reason: 'at $point');
        expect(find.text('b0'), findsNothing, reason: 'at $point');
      }
      await mouse.down(target);
      await mouse.up();
      await tester.pumpAndSettle();
      expect(picked, ['a7']);
    });

    testWidgets('resting inside the triangle hands over after the dwell', (
      tester,
    ) async {
      await pump(tester);
      final mouse = await mouseOn(tester, a);
      await tester.pumpAndSettle();
      // A short step down and right, onto Audio, still heading for the
      // submenu.
      final from = tester.getCenter(a);
      final onB = tester.getCenter(b) + const Offset(30, 0);
      await glide(tester, mouse, from, onB, steps: 4);
      await tester.pump(
        LumeMotion.menuDwell - const Duration(milliseconds: 60),
      );
      expect(find.text('a0'), findsOneWidget);
      expect(find.text('b0'), findsNothing);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.pumpAndSettle();
      expect(find.text('b0'), findsOneWidget);
      expect(find.text('a0'), findsNothing);
    });

    testWidgets('moving away from the submenu switches after the delay', (
      tester,
    ) async {
      await pump(tester);
      final mouse = await mouseOn(tester, a);
      await tester.pumpAndSettle();
      // Down and to the left: away from the submenu on the right.
      final from = tester.getCenter(a);
      final onC = tester.getCenter(c) - const Offset(60, 0);
      await glide(tester, mouse, from, onC, steps: 6);
      expect(find.text('a0'), findsOneWidget);
      await tester.pump(LumeMotion.menuSwitch);
      await tester.pumpAndSettle();
      expect(find.text('a0'), findsNothing);
    });

    testWidgets('the keyboard works as before', (tester) async {
      await pump(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('a0'), findsOneWidget);
      // The keys moved focus, so the focused item has the accent ring.
      final style = tester
          .widget<MenuItemButton>(find.byKey(const ValueKey('a0')))
          .style!;
      expect(
        style.side!.resolve({WidgetState.focused})!.color,
        LumePalette.dark.accent,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(find.text('a0'), findsNothing);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();
      expect(find.text('b0'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(picked, ['b0']);
      expect(find.text('Speed'), findsNothing);
    });

    testWidgets('Escape closes the menu', (tester) async {
      await pump(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Speed'), findsNothing);
    });
  });
}
