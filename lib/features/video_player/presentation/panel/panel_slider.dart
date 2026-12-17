import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_slider.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Labelled panel slider (docs/06 — Slider): label with the value at the
/// right, a reset icon (↺) while the value differs from [defaultValue], the
/// [LumeSlider] track, and min/max labels below in `caption`/`textTertiary`.
class PanelSlider extends StatelessWidget {
  const PanelSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.defaultValue,
    required this.onChanged,
    required this.format,
    this.step,
    super.key,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final double defaultValue;
  final ValueChanged<double> onChanged;

  /// Text for a value, e.g. `50%` or `+0.3s`.
  final String Function(double value) format;

  /// Arrow-key step in the slider's own units; defaults to 5% of the range.
  final double? step;

  double get _fraction => ((value - min) / (max - min)).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final caption = LumeType.caption.copyWith(color: context.lume.textTertiary);
    final changed = value != defaultValue;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: LumeSizes.minHit,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: LumeType.body.copyWith(
                    color: context.lume.textPrimary,
                  ),
                ),
              ),
              if (changed)
                IconButton(
                  onPressed: () => onChanged(defaultValue),
                  tooltip: l10n.panelResetTo(format(defaultValue)),
                  icon: const Icon(LucideIcons.rotateCcw),
                  iconSize: LumeSizes.tileIcon + 2,
                  color: context.lume.textSecondary,
                  hoverColor: context.lume.controlHover,
                  constraints: const BoxConstraints.tightFor(
                    width: LumeSizes.minHit,
                    height: LumeSizes.minHit,
                  ),
                  padding: EdgeInsets.zero,
                ),
              Text(
                format(value),
                style: LumeType.body.copyWith(
                  color: context.lume.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        LumeSlider(
          value: _fraction,
          semanticLabel: label,
          semanticValue: format(value),
          step: (step ?? (max - min) * 0.05) / (max - min),
          onChanged: (fraction) => onChanged(min + fraction * (max - min)),
        ),
        const SizedBox(height: LumeSpacing.xs),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(format(min), style: caption),
            Text(format(max), style: caption),
          ],
        ),
      ],
    );
  }
}
