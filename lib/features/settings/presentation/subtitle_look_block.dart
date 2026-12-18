import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/features/video_player/application/subtitle_style.dart';
import 'package:lume/features/video_player/presentation/panel/subtitle_style_page.dart'
    show formatSubtitleSize;
import 'package:lume/features/video_player/presentation/widgets/subtitle_overlay.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// Settings → Subtitles → Look (UX-11): the same controls as the player's
/// Subtitle style page, over a preview drawn the way the player draws
/// subtitles. Changes go through the same style controller, so a video
/// playing follows them and they are saved once the sliders stop.
class SubtitleLookBlock extends ConsumerWidget {
  const SubtitleLookBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final style = ref.watch(subtitleStyleControllerProvider);
    final controller = ref.read(subtitleStyleControllerProvider.notifier);
    void update(SubtitleStyleSetting next) => controller.update(next);
    const defaults = SubtitleStyleSetting();
    return SettingsSection(
      title: l10n.settingsSubtitleLook,
      group: true,
      children: [
        _Preview(style: style, sample: l10n.settingsSubtitlePreview),
        Column(
          children: [
            _SliderRow(
              key: const Key('look-size'),
              label: l10n.panelSubtitleSize,
              value: style.size.toDouble(),
              min: subtitleSizeMin.toDouble(),
              max: subtitleSizeMax.toDouble(),
              divisions: (subtitleSizeMax - subtitleSizeMin) ~/ 2,
              format: formatSubtitleSize,
              onChanged: (v) => update(style.copyWith(size: v.round())),
            ),
            _SliderRow(
              key: const Key('look-outline'),
              label: l10n.panelSubtitleOutline,
              value: style.border,
              min: 0,
              max: subtitleBorderMax,
              divisions: (subtitleBorderMax * 2).round(),
              format: (v) => v.toStringAsFixed(1),
              onChanged: (v) =>
                  update(style.copyWith(border: (v * 2).round() / 2)),
            ),
            _SliderRow(
              key: const Key('look-position'),
              label: l10n.panelSubtitlePosition,
              value: style.pos.toDouble(),
              min: subtitlePosMin.toDouble(),
              max: subtitlePosMax.toDouble(),
              divisions: subtitlePosMax - subtitlePosMin,
              format: (v) => '${v.round()}',
              onChanged: (v) => update(style.copyWith(pos: v.round())),
            ),
          ],
        ),
        // Not a SettingsRow: each swatch is its own button for a screen
        // reader, which merging would hide.
        Row(
          children: [
            Expanded(child: SettingsLabel(title: l10n.panelSubtitleColor)),
            _Swatches(
              selected: style.color,
              onPick: (hex) => update(style.copyWith(color: hex)),
            ),
          ],
        ),
        Column(
          children: [
            SettingsRow(
              title: l10n.panelSubtitleBackground,
              trailing: Switch(
                key: const Key('look-background'),
                value: style.box,
                onChanged: (on) => update(style.copyWith(box: on)),
              ),
            ),
            if (style.box)
              _SliderRow(
                key: const Key('look-opacity'),
                label: l10n.panelSubtitleOpacity,
                value: backgroundOpacity(style.bg).toDouble(),
                min: 0,
                max: 100,
                divisions: 20,
                format: (v) => l10n.panelPercent('${v.round()}'),
                onChanged: (v) => update(
                  style.copyWith(
                    bg: withBackgroundOpacity(style.bg, v.round()),
                  ),
                ),
              ),
          ],
        ),
        SettingsRow(
          title: l10n.panelAssOverride,
          hint: l10n.panelAssOverrideHint,
          trailing: Switch(
            key: const Key('look-ass'),
            value: style.assOverride,
            onChanged: (on) => update(style.copyWith(assOverride: on)),
          ),
        ),
        SettingsRow(
          title: l10n.settingsSubtitleStyle,
          hint: l10n.settingsSubtitleStyleHint,
          trailing: OutlinedButton(
            key: const Key('settings-reset-style'),
            onPressed: style == defaults ? null : controller.reset,
            child: Text(l10n.settingsResetStyle),
          ),
        ),
      ],
    );
  }
}

/// A dark frame like the player's, with the sample line drawn by the
/// player's own subtitle overlay.
class _Preview extends StatelessWidget {
  const _Preview({required this.style, required this.sample});

  final SubtitleStyleSetting style;
  final String sample;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      key: const Key('look-preview'),
      borderRadius: BorderRadius.circular(LumeRadius.md),
      child: ColoredBox(
        color: LumeColors.chrome,
        child: SizedBox(
          height: LumeSizes.subtitlePreviewHeight,
          width: double.infinity,
          child: SubtitleOverlay(
            lines: const Stream.empty(),
            aboveControls: false,
            style: style,
            sample: sample,
          ),
        ),
      ),
    ),
  );
}

/// A label, a slider and its value, on one line.
class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.format,
    required this.onChanged,
    super.key,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double value) format;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.lume;
    final shown = value.clamp(min, max);
    return Row(
      children: [
        SizedBox(
          width: LumeSizes.subtitleLookLabel,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LumeType.body.copyWith(color: palette.textPrimary),
          ),
        ),
        Expanded(
          child: Slider(
            value: shown,
            min: min,
            max: max,
            divisions: divisions,
            semanticFormatterCallback: format,
            onChanged: onChanged,
          ),
        ),
        SizedBox(
          width: LumeSizes.settingsValue,
          child: Text(
            format(shown),
            textAlign: TextAlign.end,
            style: LumeType.body.copyWith(
              color: palette.textSecondary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

/// Round colour swatches; the picked one has a ring.
class _Swatches extends StatelessWidget {
  const _Swatches({required this.selected, required this.onPick});

  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final palette = context.lume;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final hex in subtitleColorSwatches)
          Padding(
            padding: const EdgeInsets.only(left: LumeSpacing.sm),
            child: Semantics(
              button: true,
              selected: hex.toUpperCase() == selected.toUpperCase(),
              label: hex,
              child: FocusRing(
                borderRadius: BorderRadius.circular(LumeRadius.pill),
                child: InkWell(
                  key: Key('look-color-$hex'),
                  customBorder: const CircleBorder(),
                  onTap: () => onPick(hex),
                  child: Container(
                    padding: const EdgeInsets.all(LumeSizes.focusRing),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: hex.toUpperCase() == selected.toUpperCase()
                            ? palette.textPrimary
                            : Colors.transparent,
                        width: LumeSizes.focusRing,
                      ),
                    ),
                    child: Container(
                      width: LumeSizes.subtitleSwatch,
                      height: LumeSizes.subtitleSwatch,
                      decoration: BoxDecoration(
                        color: parseSubtitleColor(hex),
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.panelBorder),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
