import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/panel/panel_segmented.dart';
import 'package:lume/features/video_player/presentation/panel/panel_slider.dart';
import 'package:lume/features/video_player/presentation/panel/panel_tile.dart';
import 'package:lume/features/video_player/presentation/panel/panel_toggle.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

Widget _app(Widget child, {bool reduceMotion = false}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Scaffold(body: Center(child: child)),
    ),
  ),
);

/// Home with one row that opens a "Sub" page, which opens "Deeper".
PanelPage _home() => PanelPage(
  builder: (context) => PanelRow(
    label: 'Open sub',
    chevron: true,
    onTap: () => PanelNavigator.of(context).push(
      PanelPage(
        title: 'Sub',
        action: const Text('Reset'),
        builder: (context) => PanelRow(
          label: 'Open deeper',
          onTap: () => PanelNavigator.of(
            context,
          ).push(PanelPage(title: 'Deeper', builder: (_) => const Text('end'))),
        ),
      ),
    ),
  ),
);

void main() {
  group('FloatingPanel', () {
    testWidgets('pages slide in on push and back on the back arrow', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(FloatingPanel(home: _home(), semanticLabel: 'Player settings')),
      );
      expect(find.byTooltip('Back'), findsNothing);

      await tester.tap(find.text('Open sub'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.byType(SlideTransition), findsWidgets);
      await tester.pumpAndSettle();
      expect(find.text('Sub'), findsOneWidget);
      expect(find.text('Reset'), findsOneWidget);
      expect(find.text('Open sub'), findsNothing);

      await tester.tap(find.text('Open deeper'));
      await tester.pumpAndSettle();
      expect(find.text('Deeper'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Sub'), findsOneWidget);
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Open sub'), findsOneWidget);
      expect(find.byTooltip('Back'), findsNothing);
    });

    testWidgets('reduce motion crossfades instead of sliding', (tester) async {
      await tester.pumpWidget(
        _app(
          FloatingPanel(home: _home(), semanticLabel: 'Player settings'),
          reduceMotion: true,
        ),
      );
      await tester.tap(find.text('Open sub'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      final switcher = find.byType(AnimatedSwitcher);
      expect(
        find.descendant(of: switcher, matching: find.byType(SlideTransition)),
        findsNothing,
      );
      expect(
        find.descendant(of: switcher, matching: find.byType(FadeTransition)),
        findsWidgets,
      );
      await tester.pumpAndSettle();
      expect(find.text('Sub'), findsOneWidget);
    });

    testWidgets('is 274 wide and scrolls when taller than 70% of the window', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(800, 400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          FloatingPanel(
            semanticLabel: 'Player settings',
            home: PanelPage(
              builder: (_) => Column(
                children: [
                  for (var i = 0; i < 20; i++) PanelRow(label: 'Row $i'),
                ],
              ),
            ),
          ),
        ),
      );
      final size = tester.getSize(find.byType(FloatingPanel));
      expect(size.width, 274);
      expect(size.height, 280);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });

  group('components', () {
    testWidgets('tile shows a sentence-case label and its value', (
      tester,
    ) async {
      var taps = 0;
      await tester.pumpWidget(
        _app(
          PanelTile(
            icon: LucideIcons.gauge,
            label: 'Speed',
            value: '1x',
            onTap: () => taps++,
          ),
        ),
      );
      expect(find.text('Speed'), findsOneWidget);
      expect(find.text('1x'), findsOneWidget);
      expect(tester.getSize(find.byType(PanelTile)), const Size(105, 62));
      await tester.tap(find.byType(PanelTile));
      expect(taps, 1);
    });

    testWidgets('row shows a check when selected, a chevron otherwise', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PanelRow(label: 'English', selected: true),
              PanelRow(label: 'Playback', chevron: true, value: 'Off'),
            ],
          ),
        ),
      );
      expect(find.byIcon(LucideIcons.check), findsOneWidget);
      expect(find.byIcon(LucideIcons.chevronRight), findsOneWidget);
      expect(find.text('Off'), findsOneWidget);
      expect(tester.getSize(find.byType(PanelRow).first).height, 44);
    });

    testWidgets('toggle flips its value', (tester) async {
      bool? changed;
      await tester.pumpWidget(
        _app(
          PanelToggle(
            value: false,
            onChanged: (v) => changed = v,
            semanticLabel: 'Enable subtitles',
          ),
        ),
      );
      expect(tester.getSize(find.byType(PanelToggle)), const Size(36, 20));
      await tester.tap(find.byType(PanelToggle));
      expect(changed, isTrue);
    });

    testWidgets('segmented control picks a segment', (tester) async {
      double? picked;
      await tester.pumpWidget(
        _app(
          SizedBox(
            width: 234,
            child: PanelSegmented<double>(
              segments: const [
                Segment(0.5, '0.5x'),
                Segment(1, '1x'),
                Segment(2, '2x'),
              ],
              selected: 1,
              onChanged: (v) => picked = v,
            ),
          ),
        ),
      );
      await tester.tap(find.text('2x'));
      expect(picked, 2);
    });

    testWidgets('slider resets to its default from the reset icon', (
      tester,
    ) async {
      var value = 0.0;
      Widget slider() => _app(
        SizedBox(
          width: 234,
          child: StatefulBuilder(
            builder: (context, setState) => PanelSlider(
              label: 'Volume boost',
              value: value,
              min: 0,
              max: 100,
              defaultValue: 0,
              format: (v) => '${v.round()}%',
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      await tester.pumpWidget(slider());
      expect(find.byIcon(LucideIcons.rotateCcw), findsNothing);
      expect(find.text('0%'), findsNWidgets(2));
      expect(find.text('100%'), findsOneWidget);

      value = 40;
      await tester.pumpWidget(slider());
      await tester.pump();
      expect(find.text('40%'), findsOneWidget);
      await tester.tap(find.byIcon(LucideIcons.rotateCcw));
      await tester.pump();
      expect(value, 0);
      expect(find.byIcon(LucideIcons.rotateCcw), findsNothing);
    });
  });
}
