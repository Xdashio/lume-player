import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/widgets/subtitle_overlay.dart';
import 'package:lume/services/settings_service.dart';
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

    test('style size scales it, 46 being the standard', () {
      expect(subtitleFontSize(720, size: 23), closeTo(15.12, 0.01));
      expect(subtitleFontSize(720, size: 92), closeTo(60.48, 0.01));
    });
  });

  group('subtitleBottomPadding', () {
    test('95 is the usual place; 100 lower, 50 higher', () {
      expect(subtitleBottomPadding(720, 95, 48), 48);
      expect(subtitleBottomPadding(720, 50, 48), closeTo(372, 0.01));
      expect(subtitleBottomPadding(720, 100, 48), 12);
      expect(subtitleBottomPadding(200, 100, 8), LumeSpacing.sm);
    });
  });

  group('SubtitleOverlay', () {
    late StreamController<List<String>> lines;

    setUp(() => lines = StreamController<List<String>>.broadcast());
    tearDown(() => lines.close());

    Future<void> pump(
      WidgetTester tester, {
      required bool above,
      SubtitleStyleSetting style = const SubtitleStyleSetting(),
      String? sample,
    }) => tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 1280,
          height: 720,
          child: SubtitleOverlay(
            lines: lines.stream,
            aboveControls: above,
            style: style,
            sample: sample,
          ),
        ),
      ),
    );

    BoxDecoration boxDecoration(WidgetTester tester) =>
        tester
                .widget<DecoratedBox>(
                  find.byKey(const ValueKey('subtitle-box')),
                )
                .decoration
            as BoxDecoration;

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

    testWidgets('draws in the chosen size, color, outline and box', (
      tester,
    ) async {
      setUpView(tester);
      await pump(
        tester,
        above: false,
        style: const SubtitleStyleSetting(
          size: 92,
          color: '#FFE14D',
          border: 3,
          bg: '#80000000',
        ),
      );
      lines.add(['Styled']);
      await tester.pump();

      final texts = tester.widgetList<Text>(find.text('Styled')).toList();
      expect(texts, hasLength(2), reason: 'outline under the fill');
      final fill = texts.last.style!;
      expect(fill.color, const Color(0xFFFFE14D));
      expect(fill.fontSize, closeTo(subtitleFontSize(720) * 2, 0.01));
      final stroke = texts.first.style!.foreground!;
      expect(stroke.style, PaintingStyle.stroke);
      expect(
        stroke.strokeWidth,
        closeTo(subtitleOutlineWidth(3, fill.fontSize!), 0.001),
      );
      expect(boxDecoration(tester).color, const Color(0x80000000));
    });

    testWidgets('no box when the background is off', (tester) async {
      setUpView(tester);
      await pump(
        tester,
        above: false,
        style: const SubtitleStyleSetting(box: false),
      );
      lines.add(['Bare']);
      await tester.pump();
      expect(boxDecoration(tester).color, isNull);
      expect(find.text('Bare'), findsOneWidget, reason: 'no outline at 0');
    });

    testWidgets('position moves the line up from the bottom', (tester) async {
      setUpView(tester);
      await pump(
        tester,
        above: false,
        style: const SubtitleStyleSetting(pos: 75),
      );
      lines.add(['Higher']);
      await tester.pumpAndSettle();
      expect(gapUnderBox(tester), LumeSizes.subtitleBottom + 0.2 * 720);
    });

    testWidgets('the sample line shows only while nothing else does', (
      tester,
    ) async {
      setUpView(tester);
      await pump(tester, above: false, sample: 'Sample');
      expect(find.text('Sample'), findsOneWidget);
      lines.add(['Real line']);
      await tester.pump();
      expect(find.text('Sample'), findsNothing);
      expect(find.text('Real line'), findsOneWidget);
    });

    testWidgets('a new stream drops the line of the old one', (tester) async {
      setUpView(tester);
      await pump(tester, above: false);
      lines.add(['Old line']);
      await tester.pump();
      expect(find.text('Old line'), findsOneWidget);

      await tester.pumpWidget(
        const MaterialApp(
          home: SizedBox(
            width: 1280,
            height: 720,
            child: SubtitleOverlay(
              lines: Stream.empty(),
              aboveControls: false,
              sample: 'Sample',
            ),
          ),
        ),
      );
      expect(find.text('Old line'), findsNothing);
      expect(find.text('Sample'), findsOneWidget);
    });
  });
}
