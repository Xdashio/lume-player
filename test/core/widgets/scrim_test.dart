import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/scrim.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('gradientColourAt follows the stops', () {
    const g = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFF000000), Color(0x80000000), Color(0x00000000)],
      stops: [0, 0.5, 1],
    );
    expect(gradientColourAt(g, 0).a, 1);
    expect(gradientColourAt(g, 0.5).a, closeTo(0x80 / 255, 0.01));
    expect(gradientColourAt(g, 0.75).a, closeTo(0x40 / 255, 0.01));
    expect(gradientColourAt(g, 1).a, 0);
  });

  testWidgets('LumeScrim draws a picture, not a shader', (tester) async {
    await tester.runAsync(() async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            height: 200,
            child: LumeScrim(gradient: LumeColors.scrimTop),
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pump();
    final image = tester.widget<RawImage>(find.byType(RawImage));
    expect(image.image, isNotNull);
    expect(image.image!.height, LumeScrim.rows);
    expect(image.fit, BoxFit.fill);
    expect(find.byType(DecoratedBox), findsNothing);
  });
}
