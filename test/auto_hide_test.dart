import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/presentation/widgets/auto_hide.dart';
import 'package:material_ui/material_ui.dart';

/// Just short of the idle delay.
const _almost = Duration(milliseconds: 2400);
const _past = Duration(milliseconds: 200);

Widget _app({required bool active}) => Directionality(
  textDirection: TextDirection.ltr,
  child: AutoHide(
    active: active,
    builder: (context, visible) => SizedBox.expand(
      child: Text(visible ? 'shown' : 'hidden'),
    ),
  ),
);

MouseCursor? _cursor() =>
    RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1);

void main() {
  testWidgets('hides after 2.5s idle while playing', (tester) async {
    await tester.pumpWidget(_app(active: true));
    expect(find.text('shown'), findsOneWidget);

    await tester.pump(_almost);
    expect(find.text('shown'), findsOneWidget);

    await tester.pump(_past);
    expect(find.text('hidden'), findsOneWidget);
  });

  testWidgets('never hides while paused', (tester) async {
    await tester.pumpWidget(_app(active: false));
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('shown'), findsOneWidget);
  });

  testWidgets('mouse move shows chrome and restarts the timer', (
    tester,
  ) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(10, 10));

    await tester.pumpWidget(_app(active: true));
    await tester.pump(autoHideDelay + _past);
    expect(find.text('hidden'), findsOneWidget);

    await mouse.moveTo(const Offset(20, 20));
    await tester.pump();
    expect(find.text('shown'), findsOneWidget);

    // The timer restarted at the move, so 2.4s later it is still shown.
    await tester.pump(_almost);
    expect(find.text('shown'), findsOneWidget);
    await tester.pump(_past);
    expect(find.text('hidden'), findsOneWidget);
  });

  testWidgets('a click shows chrome again', (tester) async {
    await tester.pumpWidget(_app(active: true));
    await tester.pump(autoHideDelay + _past);
    expect(find.text('hidden'), findsOneWidget);

    await tester.tapAt(const Offset(30, 30));
    await tester.pump();
    expect(find.text('shown'), findsOneWidget);
  });

  testWidgets('pausing shows chrome and keeps it', (tester) async {
    await tester.pumpWidget(_app(active: true));
    await tester.pump(autoHideDelay + _past);
    expect(find.text('hidden'), findsOneWidget);

    await tester.pumpWidget(_app(active: false));
    expect(find.text('shown'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('shown'), findsOneWidget);
  });

  testWidgets('starting playback starts the timer', (tester) async {
    await tester.pumpWidget(_app(active: false));
    await tester.pump(const Duration(seconds: 5));

    await tester.pumpWidget(_app(active: true));
    await tester.pump(_almost);
    expect(find.text('shown'), findsOneWidget);
    await tester.pump(_past);
    expect(find.text('hidden'), findsOneWidget);
  });

  testWidgets('cursor hides with the chrome', (tester) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(10, 10));

    await tester.pumpWidget(_app(active: true));
    await tester.pump();
    expect(_cursor(), isNot(SystemMouseCursors.none));

    await tester.pump(autoHideDelay + _past);
    expect(_cursor(), SystemMouseCursors.none);

    await mouse.moveTo(const Offset(20, 20));
    await tester.pump();
    expect(_cursor(), isNot(SystemMouseCursors.none));
  });
}
