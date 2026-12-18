import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:material_ui/material_ui.dart';

/// One choice of a [PanelSegmented].
@immutable
class Segment<T> {
  const Segment(this.value, this.label, {this.semanticLabel});

  final T value;
  final String label;

  /// Read out instead of [label] (speeds show `1.25`, read `1.25x`).
  final String? semanticLabel;
}

/// Segmented control (docs/06): `tile` container, radius sm, padding 3;
/// the selected segment is `segmentSelected` with `onSegmentSelected` text.
/// Used for Speed and Zoom.
class PanelSegmented<T> extends StatelessWidget {
  const PanelSegmented({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<Segment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final duration = LumeMotion.durationOf(context, LumeMotion.fast);
    const inner = BorderRadius.all(
      Radius.circular(LumeRadius.sm - LumeSizes.segmentPadding / 2),
    );
    return Container(
      padding: const EdgeInsets.all(LumeSizes.segmentPadding),
      decoration: BoxDecoration(
        color: context.lume.tile,
        borderRadius: BorderRadius.circular(LumeRadius.sm),
      ),
      child: Row(
        children: [
          for (final segment in segments)
            Expanded(
              child: Semantics(
                button: true,
                selected: segment.value == selected,
                label: segment.semanticLabel,
                excludeSemantics: segment.semanticLabel != null,
                child: FocusRing(
                  borderRadius: inner,
                  child: InkWell(
                    onTap: () => onChanged(segment.value),
                    borderRadius: inner,
                    hoverColor: context.lume.controlHover,
                    splashFactory: NoSplash.splashFactory,
                    child: AnimatedContainer(
                      duration: duration,
                      height: LumeSizes.segmentHeight,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: segment.value == selected
                            ? context.lume.segmentSelected
                            : null,
                        borderRadius: inner,
                      ),
                      child: Text(
                        segment.label,
                        maxLines: 1,
                        style: LumeType.body.copyWith(
                          color: segment.value == selected
                              ? context.lume.onSegmentSelected
                              : context.lume.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
