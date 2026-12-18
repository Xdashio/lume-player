import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_select.dart';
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

/// Equalizer dialog (docs/07, UX-10): a header with the on/off switch, a
/// preset menu, the preamp and 10 vertical band sliders (±12 dB). Changes
/// apply at once, so the only buttons are Reset and Done. The controls dim
/// while the equalizer is off; moving one turns it on.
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

    return Dialog(
      // Opaque, so the page behind doesn't show through the dimmed sliders.
      backgroundColor: Color.alphaBlend(
        context.lume.panel,
        context.lume.surface,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LumeRadius.lg),
        side: BorderSide(color: context.lume.panelBorder),
      ),
      child: SizedBox(
        width: _dialogWidth,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(LumeSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(
                l10n: l10n,
                enabled: eq.enabled,
                onEnabled: (on) => saved(controller.setEnabled(enabled: on)),
              ),
              const SizedBox(height: LumeSpacing.lg),
              AnimatedOpacity(
                key: const Key('eq-controls'),
                opacity: eq.enabled ? 1 : LumeOpacity.off,
                duration: LumeMotion.durationOf(context, LumeMotion.fast),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PresetRow(
                      l10n: l10n,
                      eq: eq,
                      onPreset: (name) => saved(controller.setPreset(name)),
                    ),
                    const SizedBox(height: LumeSpacing.lg),
                    _PreampRow(
                      l10n: l10n,
                      eq: eq,
                      onPreamp: (db) => saved(controller.setPreamp(db)),
                    ),
                    const SizedBox(height: LumeSpacing.xl),
                    _BandsRow(l10n: l10n, eq: eq, setSlider: setSlider),
                  ],
                ),
              ),
              const SizedBox(height: LumeSpacing.xl),
              Row(
                children: [
                  TextButton(
                    onPressed: () => saved(controller.reset()),
                    child: Text(l10n.equalizerReset),
                  ),
                  const Spacer(),
                  FilledButton(
                    key: const Key('eq-done'),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.equalizerDone),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const _dialogWidth = 600.0;
const _bandSliderHeight = 140.0;

/// Title on the left; the on/off switch, with its label, on the right.
class _Header extends StatelessWidget {
  const _Header({
    required this.l10n,
    required this.enabled,
    required this.onEnabled,
  });

  final AppLocalizations l10n;
  final bool enabled;
  final ValueChanged<bool> onEnabled;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          l10n.equalizerTitle,
          style: LumeType.title.copyWith(color: context.lume.textPrimary),
        ),
      ),
      MergeSemantics(
        child: InkWell(
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          splashFactory: NoSplash.splashFactory,
          onTap: () => onEnabled(!enabled),
          child: Padding(
            padding: const EdgeInsets.only(
              left: LumeSpacing.sm,
              right: LumeSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.equalizerEnable,
                  style: LumeType.body.copyWith(
                    color: context.lume.textSecondary,
                  ),
                ),
                const SizedBox(width: LumeSpacing.sm),
                Switch(value: enabled, onChanged: onEnabled),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}

/// Preset menu row.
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
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: _labelWidth,
        child: Text(
          l10n.equalizerPreset,
          style: LumeType.body.copyWith(color: context.lume.textSecondary),
        ),
      ),
      Expanded(
        child: LumeSelect<String>(
          key: const Key('eq-preset'),
          // "Custom" shows, not pickable, once a slider was moved by hand.
          values: [for (final preset in eqPresets) preset.name],
          label: (name) => name,
          selected: eq.preset,
          placeholder: l10n.equalizerCustom,
          semanticLabel: l10n.equalizerPreset,
          width: double.infinity,
          onChanged: onPreset,
        ),
      ),
    ],
  );
}

const _labelWidth = 72.0;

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
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: _labelWidth,
        child: Text(
          l10n.equalizerPreamp,
          style: LumeType.body.copyWith(color: context.lume.textSecondary),
        ),
      ),
      Expanded(
        child: LumeSlider(
          value: _value,
          onChanged: (value) =>
              onPreamp(eqPreampMin + value * (eqPreampMax - eqPreampMin)),
          semanticLabel: l10n.equalizerPreamp,
          semanticValue: l10n.equalizerDecibels(formatDb(eq.preamp)),
        ),
      ),
      SizedBox(
        width: _dbWidth,
        child: Text(
          '${formatDb(eq.preamp)} dB',
          textAlign: TextAlign.end,
          style: LumeType.mono.copyWith(color: context.lume.textSecondary),
        ),
      ),
    ],
  );
}

const _dbWidth = 56.0;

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
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < eqBandCount; i++)
        Expanded(
          child: _BandColumn(
            bandIndex: i,
            label: eqBandLabels[i],
            gain: eq.bands[i],
            setSlider: setSlider,
          ),
        ),
    ],
  );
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
    return Column(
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
    );
  }
}
