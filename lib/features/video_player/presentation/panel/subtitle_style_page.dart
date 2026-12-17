import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/features/video_player/application/subtitle_style.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/panel/panel_slider.dart';
import 'package:lume/features/video_player/presentation/panel/panel_toggle.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// The Subtitle style page (docs/07): size, text color, outline, the box
/// behind the text and its opacity, position, and whether styled ASS
/// subtitles take this style too. Every change shows on the video at once
/// and becomes the default for all videos (`subs.style`).
PanelPage subtitleStylePage(AppLocalizations l10n) => PanelPage(
  title: l10n.panelSubtitleStyle,
  action: const _ResetStyle(),
  builder: (_) => const SubtitleStylePage(),
);

/// Text for a style size: the standard 46 reads as 100%.
String formatSubtitleSize(double size) =>
    '${(size / const SubtitleStyleSetting().size * 100).round()}%';

class SubtitleStylePage extends ConsumerStatefulWidget {
  const SubtitleStylePage({super.key});

  @override
  ConsumerState<SubtitleStylePage> createState() => _SubtitleStylePageState();
}

class _SubtitleStylePageState extends ConsumerState<SubtitleStylePage> {
  late final SubtitleStylePreview _preview;
  late final SubtitleStyleController _style;

  @override
  void initState() {
    super.initState();
    _preview = ref.read(subtitleStylePreviewProvider.notifier);
    _style = ref.read(subtitleStyleControllerProvider.notifier);
    // Not during the build that mounts the page.
    unawaited(Future.microtask(() => _preview.show(on: true)));
  }

  @override
  void dispose() {
    final preview = _preview;
    final style = _style;
    unawaited(
      Future.microtask(() {
        preview.show(on: false);
        return style.save();
      }),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = ref.watch(subtitleStyleControllerProvider);
    const defaults = SubtitleStyleSetting();
    void update(SubtitleStyleSetting next) => _style.update(next);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelSlider(
          label: l10n.panelSubtitleSize,
          value: style.size.toDouble(),
          min: subtitleSizeMin.toDouble(),
          max: subtitleSizeMax.toDouble(),
          defaultValue: defaults.size.toDouble(),
          step: 2,
          format: formatSubtitleSize,
          onChanged: (v) => update(style.copyWith(size: v.round())),
        ),
        const SizedBox(height: LumeSpacing.md),
        _ColorSwatches(
          selected: style.color,
          onPick: (hex) => update(style.copyWith(color: hex)),
        ),
        const SizedBox(height: LumeSpacing.md),
        PanelSlider(
          label: l10n.panelSubtitleOutline,
          value: style.border,
          min: 0,
          max: subtitleBorderMax,
          defaultValue: defaults.border,
          step: 0.5,
          format: (v) => v.toStringAsFixed(1),
          onChanged: (v) => update(style.copyWith(border: (v * 2).round() / 2)),
        ),
        const SizedBox(height: LumeSpacing.sm),
        PanelRow(
          label: l10n.panelSubtitleBackground,
          trailing: PanelToggle(
            value: style.box,
            semanticLabel: l10n.panelSubtitleBackground,
            onChanged: (on) => update(style.copyWith(box: on)),
          ),
          onTap: () => update(style.copyWith(box: !style.box)),
        ),
        if (style.box) ...[
          PanelSlider(
            label: l10n.panelSubtitleOpacity,
            value: backgroundOpacity(style.bg).toDouble(),
            min: 0,
            max: 100,
            defaultValue: backgroundOpacity(defaults.bg).toDouble(),
            step: 5,
            format: (v) => l10n.panelPercent('${v.round()}'),
            onChanged: (v) => update(
              style.copyWith(bg: withBackgroundOpacity(style.bg, v.round())),
            ),
          ),
          const SizedBox(height: LumeSpacing.md),
        ] else
          const SizedBox(height: LumeSpacing.sm),
        PanelSlider(
          label: l10n.panelSubtitlePosition,
          value: style.pos.toDouble(),
          min: subtitlePosMin.toDouble(),
          max: subtitlePosMax.toDouble(),
          defaultValue: defaults.pos.toDouble(),
          step: 1,
          format: (v) => '${v.round()}',
          onChanged: (v) => update(style.copyWith(pos: v.round())),
        ),
        const SizedBox(height: LumeSpacing.sm),
        PanelRow(
          label: l10n.panelAssOverride,
          trailing: PanelToggle(
            value: style.assOverride,
            semanticLabel: l10n.panelAssOverride,
            onChanged: (on) => update(style.copyWith(assOverride: on)),
          ),
          onTap: () => update(style.copyWith(assOverride: !style.assOverride)),
        ),
        Text(
          l10n.panelAssOverrideHint,
          style: LumeType.caption.copyWith(color: context.lume.textTertiary),
        ),
      ],
    );
  }
}

/// "Color" with a row of round swatches; the picked one has a ring and a
/// check.
class _ColorSwatches extends StatelessWidget {
  const _ColorSwatches({required this.selected, required this.onPick});

  final String selected;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final names = {
      '#FFFFFF': l10n.colorWhite,
      '#FFE14D': l10n.colorYellow,
      '#7FE8FF': l10n.colorCyan,
      '#8CF29A': l10n.colorGreen,
      '#FF9ECF': l10n.colorPink,
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: LumeSizes.minHit,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              l10n.panelSubtitleColor,
              style: LumeType.body.copyWith(color: context.lume.textPrimary),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final hex in subtitleColorSwatches)
              _Swatch(
                color: parseSubtitleColor(hex),
                label: names[hex] ?? hex,
                selected: hex.toUpperCase() == selected.toUpperCase(),
                onTap: () => onPick(hex),
              ),
          ],
        ),
      ],
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const size = 26.0;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: FocusRing(
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            hoverColor: context.lume.controlHover,
            splashFactory: NoSplash.splashFactory,
            child: SizedBox.square(
              dimension: LumeSizes.minHit,
              child: Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected
                          ? context.lume.accent
                          : context.lume.divider,
                      width: selected ? 2 : 1,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Container(
                      width: size,
                      height: size,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      child: selected
                          ? const Icon(
                              LucideIcons.check,
                              size: 14,
                              color: LumeColors.subtitleOutline,
                            )
                          : null,
                    ),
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

/// Header action: the standard look again. Disabled while it already is.
class _ResetStyle extends ConsumerWidget {
  const _ResetStyle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isDefault = ref.watch(
      subtitleStyleControllerProvider.select(
        (s) => s == const SubtitleStyleSetting(),
      ),
    );
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: LumeSpacing.xs),
      child: TextButton(
        onPressed: isDefault
            ? null
            : ref.read(subtitleStyleControllerProvider.notifier).reset,
        style: TextButton.styleFrom(
          foregroundColor: context.lume.accentHover,
          disabledForegroundColor: context.lume.textTertiary,
          textStyle: LumeType.caption,
          minimumSize: const Size(LumeSizes.minHit, LumeSizes.minHit),
          padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(LumeRadius.sm),
          ),
        ),
        child: Text(l10n.panelReset),
      ),
    );
  }
}
