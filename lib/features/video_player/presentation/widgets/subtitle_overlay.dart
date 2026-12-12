import 'dart:async';

import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';

/// The subtitle lines to show, joined, or empty when there is nothing.
String subtitleText(List<String> lines) => [
  for (final line in lines)
    if (line.trim().isNotEmpty) line.trim(),
].join('\n');

/// Subtitle text size for a player [height].
double subtitleFontSize(double height) => (height * LumeSizes.subtitleFontRatio)
    .clamp(LumeSizes.subtitleFontMin, LumeSizes.subtitleFontMax);

/// Subtitles over the video: a padded box clear of the frame edge, lifted
/// above the control bar while it shows ([aboveControls]).
///
/// Full style settings (size, colour, outline, position) come with P3-04.
class SubtitleOverlay extends StatefulWidget {
  const SubtitleOverlay({
    required this.lines,
    required this.aboveControls,
    this.initial = const [],
    super.key,
  });

  /// The current subtitle lines as the player shows them.
  final Stream<List<String>> lines;
  final List<String> initial;
  final bool aboveControls;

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
    final bottom = widget.aboveControls
        ? LumeSizes.subtitleAboveControls
        : LumeSizes.subtitleBottom;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) => AnimatedPadding(
          duration: LumeMotion.durationOf(context, LumeMotion.base),
          curve: LumeMotion.baseCurve,
          padding: EdgeInsets.fromLTRB(
            LumeSpacing.xxxl,
            0,
            LumeSpacing.xxxl,
            bottom,
          ),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: _text.isEmpty
                ? const SizedBox.shrink()
                : DecoratedBox(
                    decoration: BoxDecoration(
                      color: LumeColors.subtitleBox,
                      borderRadius: BorderRadius.circular(LumeRadius.sm),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LumeSpacing.lg,
                        vertical: LumeSpacing.sm,
                      ),
                      child: Text(
                        _text,
                        textAlign: TextAlign.center,
                        style: LumeType.body.copyWith(
                          color: LumeColors.textPrimary,
                          fontSize: subtitleFontSize(constraints.maxHeight),
                          height: 1.3,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
