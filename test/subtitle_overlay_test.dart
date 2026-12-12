import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/widgets/subtitle_overlay.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('subtitleText', () {
    test('joins non-empty lines, trimmed', () {
      expect(subtitleText([' Hello ', '', 'world']), 'Hello\nworld');
      expect(subtitleText(['  ', '']), isEmpty);
    });
  });

  group('subtitleFontSize', () {
    test('scales with the player height within limits', () {
      expect(subtitleFontSize(720), closeTo(30.24, 0.01));
      expect(subtitleFontSize(100), LumeSizes.subtitleFontMin);
      expect(subtitleFontSize(4000), LumeSizes.subtitleFontMax);
    });
  });

  group('SubtitleOverlay', () {
    late StreamController<List<String>> lines;

    setUp(() => lines = StreamController<List<String>>.broadcast());
    tearDown(() => lines.close());

    Future<void> pump(WidgetTester tester, {required bool above}) =>
        tester.pumpWidget(
          MaterialApp(
            home: SizedBox(
              width: 1280,
              height: 720,
              child: SubtitleOverlay(lines: lines.stream, aboveControls: above),
            ),
          ),
        );

    double gapUnderBox(WidgetTester tester) =>
        720 - tester.getBottomLeft(find.byType(DecoratedBox).last).dy;

    void setUpView(WidgetTester tester) {
      tester.view
        ..physicalSize = const Size(1280, 720)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
    }

    testWidgets('shows lines as they come and nothing between', (tester) async {
      setUpView(tester);
      await pump(tester, above: false);
      expect(find.byType(Text), findsNothing, reason: 'before');

      lines.add(['Hello there']);
      await tester.pump();
      expect(find.text('Hello there'), findsOneWidget);

      lines.add(const []);
      await tester.pump();
      await tester.pump();
      expect(find.byType(Text), findsNothing, reason: 'after');
    });

    testWidgets('box keeps padding around the text', (tester) async {
      setUpView(tester);
      await pump(tester, above: false);
      lines.add(['Padded']);
      await tester.pump();

      final box = tester.getRect(find.byType(DecoratedBox).last);
      final text = tester.getRect(find.text('Padded'));
      expect(text.left - box.left, LumeSpacing.lg);
      expect(text.top - box.top, LumeSpacing.sm);
    });

    testWidgets('sits clear of the edge, and above the controls', (
      tester,
    ) async {
      setUpView(tester);
      await pump(tester, above: false);
      lines.add(['Line']);
      await tester.pumpAndSettle();
      expect(gapUnderBox(tester), LumeSizes.subtitleBottom);

      await pump(tester, above: true);
      await tester.pumpAndSettle();
      expect(gapUnderBox(tester), LumeSizes.subtitleAboveControls);
    });
  });
}
