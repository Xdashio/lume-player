import 'package:flutter/foundation.dart' show listEquals;
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Seek bar from docs/06 — Seek bar.
///
/// - 3px track that grows to 5px on hover or drag.
/// - Buffered range in `progressBuffered`, played range in `accent`.
/// - Hover shows a time bubble above the pointer.
/// - Drag keeps a local position and seeks once, on release, so mpv is not
///   flooded with seeks.
/// - [chapters] cut 2px gaps into the track at each chapter start.
class SeekBar extends StatefulWidget {
  const SeekBar({
    required this.position,
    required this.duration,
    required this.buffered,
    required this.onSeek,
    this.chapters = const [],
    super.key,
  });

  final Duration position;
  final Duration duration;

  /// Buffered fraction 0.0–1.0.
  final double buffered;
  final ValueChanged<Duration> onSeek;

  /// Chapter start times. Empty until chapters reach PlayerState.
  final List<Duration> chapters;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> {
  bool _hovering = false;
  double? _hoverFraction;
  double? _dragFraction;

  bool get _enabled => widget.duration > Duration.zero;

  double get _played {
    final drag = _dragFraction;
    if (drag != null) return drag;
    if (!_enabled) return 0;
    final f = widget.position.inMilliseconds / widget.duration.inMilliseconds;
    return f.clamp(0.0, 1.0);
  }

  Duration _at(double fraction) => Duration(
    milliseconds: (widget.duration.inMilliseconds * fraction).round(),
  );

  double _fraction(double dx, double width) =>
      width <= 0 ? 0 : (dx / width).clamp(0.0, 1.0);

  List<double> get _chapterFractions {
    if (!_enabled) return const [];
    final ms = widget.duration.inMilliseconds;
    return [
      for (final c in widget.chapters)
        if (c > Duration.zero && c < widget.duration) c.inMilliseconds / ms,
    ];
  }

  void _onDragStart(double dx, double width) {
    if (!_enabled) return;
    setState(() => _dragFraction = _fraction(dx, width));
  }

  void _onDragUpdate(double dx, double width) {
    if (!_enabled) return;
    final f = _fraction(dx, width);
    setState(() {
      _dragFraction = f;
      _hoverFraction = f;
    });
  }

  void _onDragEnd() {
    final f = _dragFraction;
    if (f == null) return;
    widget.onSeek(_at(f));
    setState(() => _dragFraction = null);
  }

  void _onTapUp(double dx, double width) {
    if (!_enabled) return;
    widget.onSeek(_at(_fraction(dx, width)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = _enabled && (_hovering || _dragFraction != null);
    final duration = LumeMotion.durationOf(context, LumeMotion.fast);

    return Semantics(
      slider: true,
      label: l10n.playerSeek,
      value: formatPlaybackProgress(widget.position, widget.duration),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final hover = _hoverFraction;
          return MouseRegion(
            cursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
            onEnter: (_) => setState(() => _hovering = true),
            onExit: (_) => setState(() {
              _hovering = false;
              _hoverFraction = null;
            }),
            onHover: (e) => setState(
              () => _hoverFraction = _fraction(e.localPosition.dx, width),
            ),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (d) => _onTapUp(d.localPosition.dx, width),
              onHorizontalDragStart: (d) =>
                  _onDragStart(d.localPosition.dx, width),
              onHorizontalDragUpdate: (d) =>
                  _onDragUpdate(d.localPosition.dx, width),
              onHorizontalDragEnd: (_) => _onDragEnd(),
              onHorizontalDragCancel: () =>
                  setState(() => _dragFraction = null),
              child: SizedBox(
                width: width,
                height: LumeSizes.seekBarHit,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(
                          end: active
                              ? LumeSizes.seekBarHover
                              : LumeSizes.seekBar,
                        ),
                        duration: duration,
                        curve: LumeMotion.fastCurve,
                        builder: (context, thickness, _) => CustomPaint(
                          painter: SeekBarPainter(
                            played: _played,
                            buffered: _enabled
                                ? widget.buffered.clamp(0.0, 1.0)
                                : 0,
                            chapters: _chapterFractions,
                            thickness: thickness,
                            showKnob: active,
                            colors: context.lume,
                          ),
                        ),
                      ),
                    ),
                    if (_enabled && _hovering && hover != null)
                      _TimeBubble(
                        x: hover * width,
                        label: formatPlaybackTime(_at(hover)),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Time label that floats above the seek bar at the pointer.
class _TimeBubble extends StatelessWidget {
  const _TimeBubble({required this.x, required this.label});

  final double x;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: x,
      bottom: LumeSizes.seekBarHit,
      child: FractionalTranslation(
        translation: const Offset(-0.5, 0),
        child: IgnorePointer(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: LumeSpacing.sm,
              vertical: LumeSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: context.lume.panel,
              borderRadius: BorderRadius.circular(LumeRadius.sm),
              border: Border.all(color: context.lume.panelBorder),
            ),
            child: Text(
              label,
              style: LumeType.mono.copyWith(color: context.lume.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}

/// Paints track, buffered and played ranges, chapter gaps and the knob.
@visibleForTesting
class SeekBarPainter extends CustomPainter {
  SeekBarPainter({
    required this.played,
    required this.buffered,
    required this.chapters,
    required this.thickness,
    required this.showKnob,
    this.colors = LumePalette.dark,
  });

  /// Seek bar sits in the player, which stays dark in both themes.
  final LumePalette colors;

  final double played;
  final double buffered;
  final List<double> chapters;
  final double thickness;
  final bool showKnob;

  @override
  void paint(Canvas canvas, Size size) {
    final top = (size.height - thickness) / 2;
    final segments = _segments(size.width);

    void layer(double extent, Color color) {
      final paint = Paint()..color = color;
      for (final (from, to) in segments) {
        final right = to < extent ? to : extent;
        if (right <= from) continue;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(from, top, right, top + thickness),
            const Radius.circular(LumeRadius.pill),
          ),
          paint,
        );
      }
    }

    layer(size.width, colors.progressTrack);
    layer(size.width * buffered, colors.progressBuffered);
    layer(size.width * played, colors.accent);

    if (showKnob) {
      final center = Offset(size.width * played, size.height / 2);
      canvas
        ..drawCircle(
          center,
          LumeSizes.sliderKnob / 2,
          Paint()..color = colors.knob,
        )
        ..drawCircle(
          center,
          LumeSizes.sliderKnob / 2 - LumeSizes.sliderKnobRing / 2,
          Paint()
            ..color = colors.accent
            ..style = PaintingStyle.stroke
            ..strokeWidth = LumeSizes.sliderKnobRing,
        );
    }
  }

  /// Track pieces in pixels, split by a [LumeSizes.chapterGap] at each
  /// chapter start.
  List<(double, double)> _segments(double width) {
    final cuts = [for (final c in chapters) c * width]..sort();
    final result = <(double, double)>[];
    var from = 0.0;
    for (final x in cuts) {
      final to = x - LumeSizes.chapterGap / 2;
      if (to > from) result.add((from, to));
      from = x + LumeSizes.chapterGap / 2;
    }
    if (width > from) result.add((from, width));
    return result;
  }

  @override
  bool shouldRepaint(SeekBarPainter old) =>
      old.played != played ||
      old.buffered != buffered ||
      old.thickness != thickness ||
      old.colors != colors ||
      old.showKnob != showKnob ||
      !listEquals(old.chapters, chapters);
}
