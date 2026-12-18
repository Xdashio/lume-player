import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/panel/colors_page.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/panel/panel_segmented.dart';
import 'package:lume/features/video_player/presentation/panel/panel_slider.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show formatSpeed;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart' show ZoomMode;
import 'package:material_ui/material_ui.dart';

/// Speeds on the Speed control (docs/07 — Playback). Includes the ] and [
/// steps either side of 1x, so those land on a segment (UX-04); 0.25x and
/// the rest are typed in the box or stepped to with the keys.
const panelSpeeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

/// The Playback page (docs/07): Speed, Zoom, Volume boost, Modify colors.
PanelPage playbackPage(AppLocalizations l10n) => PanelPage(
  title: l10n.panelPlaybackSettings,
  builder: (_) => const PlaybackPage(),
);

class PlaybackPage extends ConsumerWidget {
  const PlaybackPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final player = ref.watch(playerControllerProvider);
    final controller = ref.read(playerControllerProvider.notifier);
    final caption = LumeType.caption.copyWith(
      color: context.lume.textSecondary,
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: LumeSizes.minHit,
          child: Row(
            children: [
              Expanded(child: Text(l10n.panelSpeed, style: caption)),
              _SpeedValue(speed: player.speed, onSubmit: controller.setRate),
            ],
          ),
        ),
        PanelSegmented<double>(
          segments: [
            // Six fit only without the x; the value above keeps it.
            for (final s in panelSpeeds)
              Segment(s, formatSpeed(s), semanticLabel: '${formatSpeed(s)}x'),
          ],
          selected: player.speed,
          onChanged: controller.setRate,
        ),
        const SizedBox(height: LumeSpacing.lg),
        SizedBox(
          height: LumeSizes.minHit,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(l10n.panelZoom, style: caption),
          ),
        ),
        PanelSegmented<ZoomMode>(
          segments: [
            Segment(ZoomMode.original, l10n.panelZoomOriginal),
            Segment(ZoomMode.fill, l10n.panelZoomFill),
            Segment(ZoomMode.stretch, l10n.panelZoomStretch),
          ],
          selected: player.zoom,
          onChanged: controller.setZoom,
        ),
        const SizedBox(height: LumeSpacing.lg),
        PanelSlider(
          label: l10n.panelVolumeBoost,
          value: player.volumeBoost,
          min: minVolumeBoost,
          max: maxVolumeBoost,
          defaultValue: minVolumeBoost,
          step: 10,
          format: (v) => l10n.panelPercent('${v.round()}'),
          onChanged: controller.setVolumeBoost,
        ),
        const SizedBox(height: LumeSpacing.sm),
        PanelRow(
          icon: LumeIcons.palette,
          label: l10n.panelModifyColors,
          chevron: true,
          onTap: () => PanelNavigator.of(context).push(colorsPage(l10n)),
        ),
      ],
    );
  }
}

/// The speed as text (`1.25x`). Double-click to type any speed 0.1–4;
/// Enter applies, Esc or leaving the box cancels.
class _SpeedValue extends StatefulWidget {
  const _SpeedValue({required this.speed, required this.onSubmit});

  final double speed;
  final ValueChanged<double> onSubmit;

  @override
  State<_SpeedValue> createState() => _SpeedValueState();
}

class _SpeedValueState extends State<_SpeedValue> {
  final _text = TextEditingController();
  final _focus = FocusNode(debugLabel: 'custom speed');
  bool _editing = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (!_focus.hasFocus && _editing) setState(() => _editing = false);
    });
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _start() {
    _text
      ..text = formatSpeed(widget.speed)
      ..selection = TextSelection(
        baseOffset: 0,
        extentOffset: _text.text.length,
      );
    setState(() => _editing = true);
    _focus.requestFocus();
  }

  void _submit(String value) {
    final speed = parseSpeed(value);
    if (speed != null) widget.onSubmit(speed);
    setState(() => _editing = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = LumeType.bodyStrong.copyWith(
      color: context.lume.textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    if (_editing) {
      return SizedBox(
        width: 72,
        child: Semantics(
          label: l10n.panelCustomSpeedLabel,
          textField: true,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  setState(() => _editing = false),
            },
            child: TextField(
              controller: _text,
              focusNode: _focus,
              style: style,
              textAlign: TextAlign.end,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp('[0-9.,x]')),
              ],
              decoration: InputDecoration(
                isDense: true,
                suffixText: 'x',
                filled: true,
                fillColor: context.lume.tile,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: LumeSpacing.sm,
                  vertical: LumeSpacing.xs,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(LumeRadius.sm),
                  borderSide: BorderSide.none,
                ),
              ),
              onSubmitted: _submit,
            ),
          ),
        ),
      );
    }
    return Tooltip(
      message: l10n.panelCustomSpeedHint,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTap: _start,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: LumeSpacing.xs),
          child: Text('${formatSpeed(widget.speed)}x', style: style),
        ),
      ),
    );
  }
}

/// A typed speed (`1.3`, `1,3`, `1.3x`) clamped to 0.1–4, or null when
/// it isn't a number.
double? parseSpeed(String text) {
  final cleaned = text
      .trim()
      .toLowerCase()
      .replaceAll('x', '')
      .replaceAll(',', '.');
  final value = double.tryParse(cleaned);
  if (value == null || value.isNaN || value <= 0) return null;
  return value.clamp(minRate, maxRate);
}
