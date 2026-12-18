import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/app.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';

double _luminance(Color c) => c.computeLuminance();

double _contrast(Color a, Color b) {
  final la = _luminance(a);
  final lb = _luminance(b);
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('themeModeFrom maps the ui.themeMode values', () {
    expect(themeModeFrom('dark'), ThemeMode.dark);
    expect(themeModeFrom('light'), ThemeMode.light);
    expect(themeModeFrom('system'), ThemeMode.system);
    expect(themeModeFrom(null), ThemeMode.system);
    expect(themeModeFrom('sepia'), ThemeMode.system);
  });

  test('lumeTheme carries the palette and its brightness', () {
    final light = lumeTheme(LumePalette.light);
    final dark = lumeTheme();
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.extension<LumePalette>(), LumePalette.light);
    expect(dark.extension<LumePalette>(), LumePalette.dark);
    expect(light.scaffoldBackgroundColor, LumePalette.light.surface);
  });

  test('a selected segment reads at a glance in both modes (UX-10)', () {
    for (final p in [LumePalette.light, LumePalette.dark]) {
      expect(
        _contrast(p.onSegmentSelected, p.segmentSelected),
        greaterThanOrEqualTo(4.5),
      );
      // The pick stands apart from the unpicked segments around it.
      expect(_contrast(p.segmentSelected, p.tile), greaterThan(1.3));
    }
    final style = lumeTheme(LumePalette.light).segmentedButtonTheme.style!;
    expect(
      style.foregroundColor!.resolve({WidgetState.selected}),
      LumePalette.light.onSegmentSelected,
    );
  });

  test('light text meets WCAG AA on its backgrounds', () {
    const p = LumePalette.light;
    for (final bg in [p.surface, p.tile, p.tileHover]) {
      expect(_contrast(p.textPrimary, bg), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.textSecondary, bg), greaterThanOrEqualTo(4.5));
      expect(_contrast(p.textTertiary, bg), greaterThanOrEqualTo(4.5));
    }
    expect(_contrast(p.onAccent, p.accent), greaterThanOrEqualTo(4.5));
    expect(_contrast(p.accent, p.surface), greaterThanOrEqualTo(4.5));
  });

  test('lerp blends between palettes', () {
    final mid = LumePalette.dark.lerp(LumePalette.light, 0.5);
    expect(mid.surface, isNot(LumePalette.dark.surface));
    final start = LumePalette.dark.lerp(LumePalette.light, 0);
    expect(start.surface, LumePalette.dark.surface);
    expect(start.brightness, Brightness.dark);
  });

  testWidgets('context.lume reads the ambient theme, dark by default', (
    tester,
  ) async {
    late LumePalette seen;
    await tester.pumpWidget(
      Builder(
        builder: (context) {
          seen = context.lume;
          return const SizedBox();
        },
      ),
    );
    expect(seen, LumePalette.dark);

    await tester.pumpWidget(
      MaterialApp(
        theme: lumeTheme(LumePalette.light),
        home: Builder(
          builder: (context) {
            seen = context.lume;
            return const SizedBox();
          },
        ),
      ),
    );
    expect(seen, LumePalette.light);
  });

  testWidgets('a dark Theme inside a light app stays dark (player)', (
    tester,
  ) async {
    late LumePalette seen;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: lumeTheme(LumePalette.light),
          home: Theme(
            data: lumeTheme(),
            child: Builder(
              builder: (context) {
                seen = context.lume;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    expect(seen, LumePalette.dark);
  });
}
