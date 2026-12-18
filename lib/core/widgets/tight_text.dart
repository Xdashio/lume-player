import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// Marks that get pulled in by [tightPunctuation].
const _tucked = {',', '.', ';', ':', '!', '?'};

/// Builds [text] as spans in which each letter that sits right before a
/// comma, full stop or other mark gets [LumeType.punctuationTuck] more
/// letter spacing, so the mark sits against its word in heavy headings.
///
/// Letter spacing is added after a glyph, so tightening the letter before
/// the mark closes the gap without moving anything else.
TextSpan tightPunctuation(String text, TextStyle style) {
  final size = style.fontSize ?? 14;
  final tight = style.copyWith(
    letterSpacing: (style.letterSpacing ?? 0) + LumeType.punctuationTuck * size,
  );
  final spans = <TextSpan>[];
  final run = StringBuffer();
  final chars = text.characters.toList();
  for (var i = 0; i < chars.length; i++) {
    final next = i + 1 < chars.length ? chars[i + 1] : '';
    if (_tucked.contains(next) && chars[i].trim().isNotEmpty) {
      if (run.isNotEmpty) {
        spans.add(TextSpan(text: run.toString()));
        run.clear();
      }
      spans.add(TextSpan(text: chars[i], style: tight));
    } else {
      run.write(chars[i]);
    }
  }
  if (run.isNotEmpty) spans.add(TextSpan(text: run.toString()));
  return TextSpan(style: style, children: spans);
}

/// A heading whose punctuation sits against its word. See
/// [tightPunctuation].
class TightText extends StatelessWidget {
  /// Creates the heading.
  const TightText(this.text, {required this.style, super.key});

  /// The words to show.
  final String text;

  /// The heading style, usually [LumeType.display].
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      Text.rich(tightPunctuation(text, style), semanticsLabel: text);
}
