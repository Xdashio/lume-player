import 'package:flutter_test/flutter_test.dart';
import 'package:lume/app.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Lume shows a blank dark window', (WidgetTester tester) async {
    await tester.pumpWidget(const LumeApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    // Blank content: nothing rendered but the black background.
    expect(find.byType(Text), findsNothing);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is ColoredBox && widget.color == Colors.black,
      ),
      findsOneWidget,
    );
  });
}
