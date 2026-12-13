import 'dart:async';

import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/application/subtitle_style.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// The subtitle lines to show, joined, or empty when there is nothing.
String subtitleText(List<String> lines) => [
  for (final line in lines)
    if (line.trim().isNotEmpty) line.trim(),
].join('\n');

/// Subtitle text size for a player [height] at style [size] (46 is the
/// standard size; 20–100 scale it).
double subtitleFontSize(double height, {int size = 46}) =>
    (height * LumeSizes.subtitleFontRatio).clamp(
      LumeSizes.subtitleFontMin,
      LumeSizes.subtitleFontMax,
    ) *
    size /
    const SubtitleStyleSetting().size;

/// Space under the subtitles for a player [height]: [base] at the standard
/// position 95, lower toward 100 (the bottom edge) and higher toward 50
/// (the middle), as with mpv's `sub-pos`.
double subtitleBottomPadding(double height, int pos, double base) {
  final standard = const SubtitleStyleSetting().pos;
  return (base + (standard - pos) / 100 * height).clamp(
    LumeSpacing.sm,
    double.infinity,
  );
}

/// Outline thickness for style [border] (0–5) at [fontSize].
double subtitleOutlineWidth(double border, double fontSize) =>
    border * fontSize / 15;

/// Subtitles over the video in the user's [style] (P3-04): size, color,
/// outline, the box behind the text and position. Lifted above the
/// control bar while it shows ([aboveControls]). [sample] shows while no
/// subtitle is on screen, so the style page's changes can be seen.
class SubtitleOverlay extends StatefulWidget {
  const SubtitleOverlay({
    required this.lines,
    required this.aboveControls,
    this.initial = const [],
    this.style = const SubtitleStyleSetting(),
    this.sample,
    super.key,
  });

  /// The current subtitle lines as the player shows them.
  final Stream<List<String>> lines;
  final List<String> initial;
  final bool aboveControls;
  final SubtitleStyleSetting style;
  final String? sample;

  @override
  State<SubtitleOverlay> createState() => _SubtitleOverlayState();
}

class _SubtitleOverlayState extends State<SubtitleOverlay> {
  late String _text = subtitleText(widget.initial);
  StreamSubscription<List<String>>? _subscription;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(SubtitleOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.lines != widget.lines) {
      unawaited(_subscription?.cancel());
      // The old stream's line is no longer the one to show.
      _text = subtitleText(widget.initial);
      _listen();
    }
  }

  void _listen() {
    _subscription = widget.lines.listen((lines) {
      final text = subtitleText(lines);
      if (text != _text) setState(() => _text = text);
    });
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.style;
    final base = widget.aboveControls
        ? LumeSizes.subtitleAboveControls
        : LumeSizes.subtitleBottom;
    final text = _text.isEmpty ? (widget.sample ?? '') : _text;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;
          final fontSize = subtitleFontSize(height, size: style.size);
          final background = parseSubtitleColor(style.bg);
          return AnimatedPadding(
            duration: LumeMotion.durationOf(context, LumeMotion.base),
            curve: LumeMotion.baseCurve,
            padding: EdgeInsets.fromLTRB(
              LumeSpacing.xxxl,
              0,
              LumeSpacing.xxxl,
              subtitleBottomPadding(height, style.pos, base),
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: text.isEmpty
                  ? const SizedBox.shrink()
                  : DecoratedBox(
                      key: const ValueKey('subtitle-box'),
                      decoration: BoxDecoration(
                        color: style.box ? background : null,
                        borderRadius: BorderRadius.circular(LumeRadius.sm),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: LumeSpacing.lg,
                          vertical: LumeSpacing.sm,
                        ),
                        child: _SubtitleText(
                          text: text,
                          fontSize: fontSize,
                          color: parseSubtitleColor(style.color),
                          outline: subtitleOutlineWidth(style.border, fontSize),
                        ),
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}

/// The subtitle text, with a black outline drawn under it when [outline]
/// is above 0.
class _SubtitleText extends StatelessWidget {
  const _SubtitleText({
    required this.text,
    required this.fontSize,
    required this.color,
    required this.outline,
  });

  final String text;
  final double fontSize;
  final Color color;
  final double outline;

  @override
  Widget build(BuildContext context) {
    final base = LumeType.body.copyWith(fontSize: fontSize, height: 1.3);
    final fill = Text(
      text,
      textAlign: TextAlign.center,
      style: base.copyWith(color: color),
    );
    if (outline <= 0) return fill;
    return Stack(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = outline
              ..strokeJoin = StrokeJoin.round
              ..color = LumeColors.subtitleOutline,
          ),
        ),
        fill,
      ],
    );
  }
}
