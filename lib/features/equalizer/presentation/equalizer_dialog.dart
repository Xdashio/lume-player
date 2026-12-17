import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_slider.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/equalizer/application/eq_controller.dart';
import 'package:lume/features/equalizer/presentation/eq_slider.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/eq_filter.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the equalizer dialog (docs/07 — Equalizer dialog, docs/08 — Ctrl+E).
Future<void> showEqualizerDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => const EqualizerDialog(),
);

/// Equalizer dialog: on/off toggle, preset dropdown, preamp, 10 vertical
/// band sliders (±12 dB) and Reset (docs/07).
class EqualizerDialog extends ConsumerWidget {
  const EqualizerDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final eq = ref.watch(eqControllerProvider);
    final controller = ref.read(eqControllerProvider.notifier);

    // A change that couldn't be saved says so; it still plays as set.
    void saved(Future<Result<void, LumeError>> change) => unawaited(
      change.then((result) {
        if (result.isFailure && context.mounted) {
          unawaited(showToast(context, l10n.equalizerSaveFailed));
        }
      }),
    );

    void setSlider(int index, double value) =>
        saved(controller.setBand(index, value));

    return AlertDialog(
      backgroundColor: context.lume.panel,
      title: Text(
        l10n.equalizerTitle,
        style: LumeType.title.copyWith(color: context.lume.textPrimary),
      ),
      content: SizedBox(
        width: _dialogWidth,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile(
                title: Text(
                  l10n.equalizerEnable,
                  style: LumeType.body.copyWith(
                    color: context.lume.textPrimary,
                  ),
                ),
                value: eq.enabled,
                onChanged: (on) => saved(controller.setEnabled(enabled: on)),
              ),
              const SizedBox(height: LumeSpacing.lg),
              _PresetRow(
                l10n: l10n,
                eq: eq,
                onPreset: (name) => saved(controller.setPreset(name)),
              ),
              // Windows' libmpv can't apply a preamp (docs/04).
              if (!Platform.isWindows) ...[
                const SizedBox(height: LumeSpacing.lg),
                _PreampRow(
                  l10n: l10n,
                  eq: eq,
                  onPreamp: (db) => saved(controller.setPreamp(db)),
                ),
              ],
              const SizedBox(height: LumeSpacing.lg),
              _BandsRow(l10n: l10n, eq: eq, setSlider: setSlider),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            l10n.actionCancel,
            style: LumeType.body.copyWith(color: context.lume.textSecondary),
          ),
        ),
        TextButton(
          onPressed: () => saved(controller.reset()),
          child: Text(
            l10n.equalizerReset,
            style: LumeType.bodyStrong.copyWith(color: context.lume.accent),
          ),
        ),
      ],
    );
  }
}

const _dialogWidth = 640.0;
const _bandSliderHeight = 120.0;

/// Preset dropdown row.
class _PresetRow extends StatelessWidget {
  const _PresetRow({
    required this.l10n,
    required this.eq,
    required this.onPreset,
  });

  final AppLocalizations l10n;
  final EqState eq;
  final ValueChanged<String> onPreset;

  @override
  Widget build(BuildContext context) {
    final custom = eqPresetByName(eq.preset) == null;
    return Row(
      children: [
        SizedBox(
          width: LumeSizes.trackDuration,
          child: Text(
            l10n.equalizerPreset,
            style: LumeType.body.copyWith(color: context.lume.textSecondary),
          ),
        ),
        const SizedBox(width: LumeSpacing.md),
        Expanded(
          child: DropdownButton<String>(
            isExpanded: true,
            value: custom ? eqCustomPreset : eq.preset,
            items: [
              // Shown, not pickable, once a slider was moved by hand.
              if (custom)
                DropdownMenuItem<String>(
                  value: eqCustomPreset,
                  enabled: false,
                  child: Text(
                    l10n.equalizerCustom,
                    style: LumeType.body.copyWith(
                      color: context.lume.textSecondary,
                    ),
                  ),
                ),
              for (final preset in eqPresets)
                DropdownMenuItem<String>(
                  value: preset.name,
                  child: Text(
                    preset.name,
                    style: LumeType.body.copyWith(
                      color: context.lume.textPrimary,
                    ),
                  ),
                ),
            ],
            onChanged: (value) {
              if (value != null) onPreset(value);
            },
          ),
        ),
      ],
    );
  }
}

/// Preamp slider row.
class _PreampRow extends StatelessWidget {
  const _PreampRow({
    required this.l10n,
    required this.eq,
    required this.onPreamp,
  });

  final AppLocalizations l10n;
  final EqState eq;
  final ValueChanged<double> onPreamp;

  double get _value => (eq.preamp - eqPreampMin) / (eqPreampMax - eqPreampMin);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.equalizerPreamp,
          style: LumeType.body.copyWith(color: context.lume.textSecondary),
        ),
        const SizedBox(height: LumeSpacing.xs),
        Row(
          children: [
            Expanded(
              child: LumeSlider(
                value: _value,
                onChanged: (value) =>
                    onPreamp(eqPreampMin + value * (eqPreampMax - eqPreampMin)),
                semanticLabel: l10n.equalizerPreamp,
                semanticValue: l10n.equalizerDecibels(formatDb(eq.preamp)),
              ),
            ),
            const SizedBox(width: LumeSpacing.sm),
            Text(
              '${formatDb(eq.preamp)} dB',
              style: LumeType.mono.copyWith(color: context.lume.textSecondary),
            ),
          ],
        ),
      ],
    );
  }
}

/// The 10 vertical band sliders.
class _BandsRow extends StatelessWidget {
  const _BandsRow({
    required this.l10n,
    required this.eq,
    required this.setSlider,
  });

  final AppLocalizations l10n;
  final EqState eq;
  final void Function(int index, double value) setSlider;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < eqBandCount; i++) ...[
          _BandColumn(
            bandIndex: i,
            label: eqBandLabels[i],
            gain: eq.bands[i],
            setSlider: setSlider,
          ),
          if (i < eqBandCount - 1) const SizedBox(width: LumeSpacing.sm),
        ],
      ],
    );
  }
}

/// One band: label above, vertical slider in the middle, dB value below.
class _BandColumn extends StatelessWidget {
  const _BandColumn({
    required this.bandIndex,
    required this.label,
    required this.gain,
    required this.setSlider,
  });

  final int bandIndex;
  final String label;
  final double gain;
  final void Function(int index, double value) setSlider;

  double get _value => (gain - eqBandMin) / (eqBandMax - eqBandMin);

  @override
  Widget build(BuildContext context) {
    final db = formatDb(gain);
    return SizedBox(
      width: 52,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: LumeType.caption.copyWith(color: context.lume.textSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: LumeSpacing.xs),
          SizedBox(
            height: _bandSliderHeight,
            child: EqSlider(
              value: _value,
              onChanged: (value) => setSlider(
                bandIndex,
                eqBandMin + value * (eqBandMax - eqBandMin),
              ),
              semanticLabel: '${eqBandLabels[bandIndex]} Hz, $db dB',
              semanticValue: '$db dB',
            ),
          ),
          const SizedBox(height: LumeSpacing.xs),
          Text(
            '$db dB',
            style: LumeType.mono.copyWith(color: context.lume.textSecondary),
          ),
        ],
      ),
    );
  }
}
