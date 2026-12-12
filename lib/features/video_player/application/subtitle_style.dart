import 'dart:async';

import 'package:flutter/painting.dart' show Color;
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';
import 'package:riverpod/riverpod.dart' show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'subtitle_style.g.dart';

/// Ranges of the Subtitle style page (docs/04 — style rows). Size shows as
/// 50–200% of the standard 46.
const subtitleSizeMin = 23;
const subtitleSizeMax = 92;
const subtitleBorderMax = 5.0;
const subtitlePosMin = 50;
const subtitlePosMax = 100;

/// Text colors offered on the style page, as `#RRGGBB`.
const subtitleColorSwatches = [
  '#FFFFFF',
  '#FFE14D',
  '#7FE8FF',
  '#8CF29A',
  '#FF9ECF',
];

/// Style changes are written to settings once the sliders stop this long.
const subtitleStyleSaveDelay = Duration(milliseconds: 500);

/// `#RRGGBB` or `#AARRGGBB` as a [Color]; white when it doesn't parse.
Color parseSubtitleColor(String hex) {
  final digits = hex.replaceFirst('#', '');
  final value = int.tryParse(digits, radix: 16);
  if (value == null) return const Color(0xFFFFFFFF);
  if (digits.length == 6) return Color(0xFF000000 | value);
  if (digits.length == 8) return Color(value);
  return const Color(0xFFFFFFFF);
}

/// Opacity 0–100 of a `#AARRGGBB` background.
int backgroundOpacity(String bg) =>
    (parseSubtitleColor(bg).a * 100).round().clamp(0, 100);

/// [bg] with its alpha set to [percent] (0–100), keeping the color.
String withBackgroundOpacity(String bg, int percent) {
  final color = parseSubtitleColor(bg);
  final alpha = (percent.clamp(0, 100) * 255 / 100).round();
  final argb = alpha << 24 | (color.toARGB32() & 0xFFFFFF);
  return '#${argb.toRadixString(16).padLeft(8, '0').toUpperCase()}';
}

/// The subtitle style in use: Lume's overlay draws with it, and the style
/// page changes it live. Each change is saved to `subs.style` as the
/// default for every video once the user stops for a moment.
@Riverpod(keepAlive: true)
class SubtitleStyleController extends _$SubtitleStyleController {
  Timer? _saveTimer;
  bool _unsaved = false;

  @override
  SubtitleStyleSetting build() {
    ref
      ..onDispose(() => _saveTimer?.cancel())
      ..listen(appSettingsControllerProvider, (_, next) {
        final saved = next.value?.subsStyle;
        if (saved != null && !_unsaved) state = saved;
      });
    return ref.read(appSettingsControllerProvider).value?.subsStyle ??
        const SubtitleStyleSetting();
  }

  /// Applies [style] now and saves it shortly after.
  void update(SubtitleStyleSetting style) {
    if (style == state) return;
    state = style;
    _unsaved = true;
    _saveTimer?.cancel();
    _saveTimer = Timer(subtitleStyleSaveDelay, () => unawaited(save()));
  }

  /// Back to the standard look.
  void reset() => update(const SubtitleStyleSetting());

  /// Writes a pending change now.
  Future<void> save() async {
    _saveTimer?.cancel();
    if (!_unsaved || !ref.mounted) return;
    final style = state;
    await ref.read(appSettingsControllerProvider.notifier).setSubsStyle(style);
    if (state == style) _unsaved = false;
  }
}

/// True while the style page is open: the overlay then shows a sample
/// line when no subtitle is on screen, so changes can be seen.
@Riverpod(keepAlive: true)
class SubtitleStylePreview extends _$SubtitleStylePreview {
  @override
  bool build() => false;

  void show({required bool on}) {
    if (ref.mounted) state = on;
  }
}

/// Subtitle codecs whose look comes from the file (styled ASS/SSA).
const _styledCodecs = {'ass', 'ssa'};

/// Image subtitles: there is no text for Lume to draw.
const _imageCodecs = {
  'hdmv_pgs_subtitle',
  'pgssub',
  'dvd_subtitle',
  'dvdsub',
  'dvb_subtitle',
  'dvbsub',
  'xsub',
};

/// Whether mpv draws the subtitle track with [codec] instead of Lume: image
/// subtitles always, styled ASS/SSA tracks unless [assOverride] says to use
/// Lume's style for them too.
bool mpvDrawsSubtitles(String? codec, {required bool assOverride}) {
  final name = codec?.toLowerCase();
  if (name == null) return false;
  if (_imageCodecs.contains(name)) return true;
  return _styledCodecs.contains(name) && !assOverride;
}

/// The codec of the subtitle track shown now, or null.
String? shownSubtitleCodec(PlayerState player) {
  final id = player.selectedSubtitleId;
  for (final track in player.tracks.subtitle) {
    if (track.id == id) return track.codec;
  }
  return null;
}

/// Who draws the subtitles now: true for mpv (inside the picture), false
/// for Lume's overlay.
@Riverpod(keepAlive: true)
bool subtitlesDrawnByMpv(Ref ref) {
  // Until the saved style is read, the ASS override isn't known.
  if (ref.watch(appSettingsControllerProvider).value == null) return false;
  final codec = ref.watch(playerControllerProvider.select(shownSubtitleCodec));
  final assOverride = ref.watch(
    subtitleStyleControllerProvider.select((s) => s.assOverride),
  );
  return mpvDrawsSubtitles(codec, assOverride: assOverride);
}

/// Keeps mpv's own subtitle drawing in step with [subtitlesDrawnByMpv] and
/// the C key: mpv shows subtitles only when it is the one drawing them and
/// they are switched on.
@Riverpod(keepAlive: true)
class SubtitleRenderer extends _$SubtitleRenderer {
  /// mpv starts with its own subtitle drawing off (media_kit's default).
  bool _applied = false;

  @override
  void build() {
    ref.listen(
      playerControllerProvider.select(
        (PlayerState s) => s.media != null && s.subtitlesVisible,
      ),
      (_, _) => _apply(),
    );
    ref.listen(subtitlesDrawnByMpvProvider, (_, _) => _apply());
    _apply();
  }

  void _apply() {
    final player = ref.read(playerControllerProvider);
    final show =
        player.media != null &&
        player.subtitlesVisible &&
        ref.read(subtitlesDrawnByMpvProvider);
    if (show == _applied) return;
    _applied = show;
    unawaited(ref.read(playerServiceProvider).setMpvSubtitles(show: show));
  }
}
