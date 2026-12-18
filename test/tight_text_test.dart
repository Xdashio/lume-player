import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/tight_text.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const style = TextStyle(fontSize: 32, letterSpacing: -0.5);

  List<TextSpan> spans(String text) =>
      tightPunctuation(text, style).children!.cast<TextSpan>();

  test('the letter before a comma or full stop is tucked in', () {
    final parts = spans('here, or one.');
    expect(parts.map((s) => s.text).join(), 'here, or one.');
    final tucked = parts.where((s) => s.style != null).toList();
    expect(tucked.map((s) => s.text), ['e', 'e']);
    expect(
      tucked.first.style!.letterSpacing,
      closeTo(-0.5 + LumeType.punctuationTuck * 32, 0.001),
    );
  });

  test('text with no marks stays one span', () {
    final parts = spans('Drop a video');
    expect(parts, hasLength(1));
    expect(parts.single.style, isNull);
  });

  test('a space before a mark is left alone', () {
    final parts = spans('wait ...');
    expect(parts.where((s) => s.style != null).map((s) => s.text), ['.', '.']);
  });
}
