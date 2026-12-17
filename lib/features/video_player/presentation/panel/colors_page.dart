import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_slider.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/video_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Arrow-key step for every color slider, in the slider's own units.
const colorSliderStep = 5.0;

/// The Modify colors page (docs/07): Brightness, Contrast, Saturation and
/// Hue sliders, each with its own reset, and "Reset all" in the header.
PanelPage colorsPage(AppLocalizations l10n) => PanelPage(
  title: l10n.panelModifyColors,
  action: const _ResetAll(),
  builder: (_) => const ColorsPage(),
);

class ColorsPage extends ConsumerWidget {
  const ColorsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final colors = ref.watch(playerControllerProvider.select((s) => s.colors));
    final controller = ref.read(playerControllerProvider.notifier);
    String plain(double v) => '${v.round()}';
    String percent(double v) => l10n.panelPercent('${v.round()}');
    String degrees(double v) => l10n.panelDegrees('${v.round()}');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelSlider(
          label: l10n.panelBrightness,
          value: colors.brightness.toDouble(),
          min: VideoColors.minBrightness.toDouble(),
          max: VideoColors.maxBrightness.toDouble(),
          defaultValue: VideoColors.defaultBrightness.toDouble(),
          step: colorSliderStep,
          format: plain,
          onChanged: (v) =>
              controller.setColors(colors.copyWith(brightness: v.round())),
        ),
        const SizedBox(height: LumeSpacing.md),
        PanelSlider(
          label: l10n.panelContrast,
          value: colors.contrast.toDouble(),
          min: VideoColors.minContrast.toDouble(),
          max: VideoColors.maxContrast.toDouble(),
          defaultValue: VideoColors.defaultContrast.toDouble(),
          step: colorSliderStep,
          format: percent,
          onChanged: (v) =>
              controller.setColors(colors.copyWith(contrast: v.round())),
        ),
        const SizedBox(height: LumeSpacing.md),
        PanelSlider(
          label: l10n.panelSaturation,
          value: colors.saturation.toDouble(),
          min: VideoColors.minSaturation.toDouble(),
          max: VideoColors.maxSaturation.toDouble(),
          defaultValue: VideoColors.defaultSaturation.toDouble(),
          step: colorSliderStep,
          format: percent,
          onChanged: (v) =>
              controller.setColors(colors.copyWith(saturation: v.round())),
        ),
        const SizedBox(height: LumeSpacing.md),
        PanelSlider(
          label: l10n.panelHue,
          value: colors.hue.toDouble(),
          min: VideoColors.minHue.toDouble(),
          max: VideoColors.maxHue.toDouble(),
          defaultValue: VideoColors.defaultHue.toDouble(),
          step: colorSliderStep,
          format: degrees,
          onChanged: (v) =>
              controller.setColors(colors.copyWith(hue: v.round())),
        ),
      ],
    );
  }
}

/// Header action: puts all four colors back to their defaults. Disabled
/// while they already are.
class _ResetAll extends ConsumerWidget {
  const _ResetAll();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isDefault = ref.watch(
      playerControllerProvider.select((s) => s.colors.isDefault),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: LumeSpacing.xs),
      child: TextButton(
        onPressed: isDefault
            ? null
            : ref.read(playerControllerProvider.notifier).resetColors,
        style: TextButton.styleFrom(
          foregroundColor: context.lume.textPrimary,
          disabledForegroundColor: context.lume.textTertiary,
          textStyle: LumeType.caption,
          minimumSize: const Size(LumeSizes.minHit, LumeSizes.minHit),
          padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LumeRadius.sm),
          ),
        ),
        child: Text(l10n.panelResetAll),
      ),
    );
  }
}
