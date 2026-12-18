import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:lume/core/languages.dart';
import 'package:lume/services/eq_filter.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/video_colors.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'player_service.g.dart';

/// PlayerEngine provider — swap with FakeEngine in tests.
@Riverpod(keepAlive: true)
PlayerEngine playerEngine(Ref ref) {
  // Override this provider in tests with a FakeEngine.
  throw UnimplementedError(
    'playerEngineProvider must be overridden with a concrete PlayerEngine.',
  );
}

/// Where a subtitle track comes from, as mpv's `track-list` tells it.
typedef MpvSubtitleSource = ({
  bool external,
  String? file,
  int? ffIndex,
  bool image,
  String? codec,
});

/// PlayerService wraps a PlayerEngine and exposes typed playback controls.
/// It translates UI actions to mpv calls via the engine interface.
class PlayerService {
  PlayerService(
    this._engine, {
    ColorBackend? colorBackend,
    this.colorSyncDelay = const Duration(seconds: 1),
    bool? preampByVolume,
  }) : colorBackend = colorBackend ?? defaultColorBackend(),
       preampByVolume = preampByVolume ?? Platform.isWindows;

  final PlayerEngine _engine;

  /// How [setColors] reaches mpv on this platform.
  final ColorBackend colorBackend;

  /// Colors the running filter shows now (Linux).
  VideoColors _applied = const VideoColors();

  /// Colors written into the `vf` option string. `vf-command` changes the
  /// running filter but not the option, and mpv rebuilds filters from the
  /// option (e.g. for the next file), so the option is brought up to date
  /// once the sliders have been still for [colorSyncDelay].
  VideoColors _inOption = const VideoColors();
  Timer? _colorSync;

  /// How long the color sliders stay still before the `vf` option is
  /// rewritten with the latest values.
  final Duration colorSyncDelay;

  /// Whether the EQ preamp is applied through mpv's `volume` instead of a
  /// lavfi `volume` stage. The libmpv bundled on Windows has no `volume`
  /// filter (docs/04), so there the preamp scales the volume Lume sends.
  final bool preampByVolume;

  /// The volume the app asked for, before the preamp ([preampByVolume]).
  double _volume = 100;

  /// What [_volume] is multiplied by to apply the preamp. mpv's software
  /// volume is cubic (gain = (volume/100)^3), so +p dB is 10^(p/60).
  double _preampFactor = 1;

  /// The underlying engine (for VideoController access).
  PlayerEngine get engine => _engine;

  /// Engine events. With [preampByVolume], volume readings are given back
  /// without the preamp, so the app sees the volume it set.
  Stream<EngineEvent> get events {
    if (!preampByVolume) return _engine.events;
    return _engine.events.map(
      (event) =>
          event.whenOrNullCustom(
            volume: (v) {
              _volume = v / _preampFactor;
              return EngineEvent.volume(_volume);
            },
          ) ??
          event,
    );
  }

  Future<void> open(List<String> paths, {int index = 0}) =>
      _engine.open(paths, index: index);

  /// Turns the picture on for a video, or off for music (`vid=no`, so
  /// cover art isn't drawn as video; docs/04 — Music vs video). mpv keeps
  /// it for the files opened after.
  Future<void> setVideoOutput({required bool on}) =>
      _engine.setProperty('vid', on ? 'auto' : 'no');

  /// Music loudness (`replaygain`: off, track or album) and gapless
  /// playback (`gapless-audio`), from Settings → Music (docs/03).
  Future<void> setMusicOptions({
    required String replayGain,
    required bool gapless,
  }) async {
    await _engine.setProperty('replaygain', replayGain);
    await _engine.setProperty('gapless-audio', gapless ? 'weak' : 'no');
  }

  Future<void> play() => _engine.play();

  /// Queue edits on the open playlist (docs/04 — never reopen it while
  /// playing): add at the end, move to an index, remove, play one.
  Future<void> addToPlaylist(String path) => _engine.add(path);
  Future<void> movePlaylistEntry(int from, int to) => _engine.move(from, to);
  Future<void> removePlaylistEntry(int index) => _engine.remove(index);
  Future<void> playPlaylistEntry(int index) => _engine.jump(index);
  Future<void> setRepeat(QueueRepeat mode) => _engine.setRepeat(mode);

  Future<void> pause() => _engine.pause();

  /// Stops and unloads what plays (docs/04): no sound keeps going.
  Future<void> stop() => _engine.stop();

  /// Sets mpv's hardware decoding mode (`player.hwdec`) while it plays:
  /// mpv switches decoders on the fly.
  Future<void> setHardwareDecoding(String mode) =>
      _engine.setProperty('hwdec', mode);

  /// Sends sound to the output named [name] (`audio.device`); `auto`
  /// follows the system's default. mpv moves what plays at once.
  Future<void> setAudioDevice(String name) =>
      _engine.setProperty('audio-device', name);

  /// The outputs mpv can play to, `auto` first (mpv
  /// `audio-device-list`). Empty when mpv can't list them.
  Future<List<AudioDevice>> audioDevices() async {
    try {
      return parseAudioDevices(await _engine.getProperty('audio-device-list'));
    } on Object {
      return const [];
    }
  }

  /// Preferred subtitle and audio languages (`slang`, `alang`), from
  /// Settings. mpv picks tracks with them for the files opened after.
  Future<void> setPreferredLanguages({
    required List<String> subtitles,
    required List<String> audio,
  }) async {
    await _engine.setProperty('slang', mpvLanguageList(subtitles));
    await _engine.setProperty('alang', mpvLanguageList(audio));
  }

  /// Whether mpv loads subtitle files next to a video (`sub-auto`).
  Future<void> setSidecarSubtitles({required bool enabled}) =>
      _engine.setProperty('sub-auto', enabled ? 'fuzzy' : 'no');

  /// How mpv decodes and draws the video now, for the log: the hardware
  /// decoder in use (`no` for the CPU), the codec, and the frames dropped.
  Future<String> videoDecoderReport() async {
    Future<String> read(String name) async {
      try {
        final value = (await _engine.getProperty(name)).trim();
        return value.isEmpty ? '?' : value;
      } on Object {
        return '?';
      }
    }

    return 'hwdec=${await read('hwdec')} '
        'in-use=${await read('hwdec-current')} '
        'codec=${await read('video-codec')} '
        'vo=${await read('current-vo')} '
        'dropped=${await read('frame-drop-count')} '
        'decoder-dropped=${await read('decoder-frame-drop-count')}';
  }

  Future<void> seek(Duration position) => _engine.seek(position);

  /// Relative seek in seconds (docs/04 — ±10s = relative).
  Future<void> seekRelative(int seconds) =>
      _engine.command(['seek', seconds.toString(), 'relative']);

  Future<void> setRate(double rate) => _engine.setRate(rate);

  Future<void> setVolume(double volume) {
    _volume = volume;
    return _engine.setVolume(volume * _preampFactor);
  }

  /// With [always], mpv stops at the end of every file instead of moving to
  /// the next one (sleep timer "End of file"); otherwise only after the last.
  Future<void> setStopAtEndOfFile({required bool always}) =>
      _engine.setProperty('keep-open', always ? 'always' : 'yes');

  Future<void> setMute(bool mute) =>
      _engine.setProperty('mute', mute ? 'yes' : 'no');

  Future<void> setAudioTrack(int? trackId) => _engine.setAudioTrack(trackId);

  /// The user's audio delay in ms (output + video); positive plays sound
  /// later.
  /// It adds to [pipelineAudioDelay], which lines sound up with the picture.
  Future<void> setAudioDelay(int ms) => _engine.setProperty(
    'audio-delay',
    _seconds(pipelineAudioDelay + ms / 1000),
  );

  Future<void> setSubtitleTrack(int? trackId) =>
      _engine.setSubtitleTrack(trackId);

  Future<void> setSubtitleVisibility(bool visible) =>
      _engine.setProperty('sub-visibility', visible ? 'yes' : 'no');

  /// Lets mpv draw subtitles into the picture ([show]), in their own ASS
  /// styling (`sub-ass` is on from the start, see initOptions), or leaves
  /// the drawing to Lume's overlay (P3-04).
  Future<void> setMpvSubtitles({required bool show}) =>
      _engine.setProperty('sub-visibility', show ? 'yes' : 'no');

  /// Loads the subtitle file at [path]; [select] shows it now, otherwise
  /// it is only listed.
  Future<void> addSubtitleFile(String path, {bool select = true}) =>
      _engine.command(['sub-add', path, if (select) 'select' else 'auto']);

  /// The subtitle track mpv shows now (`sid`), or null for none.
  Future<int?> currentSubtitleTrack() async =>
      int.tryParse((await _engine.getProperty('sid')).trim());

  Future<void> setSubtitleDelay(double seconds) =>
      _engine.setProperty('sub-delay', seconds.toString());

  /// Line heard now (UX-12): moves a subtitle line to the playback
  /// position. The line on screen if there is one, else the next line
  /// (mpv `sub-step 1`). Returns the new `sub-delay`, or null when mpv
  /// reports none (no subtitles).
  Future<double?> lineHeardNow() async {
    Future<double?> number(String name) async {
      try {
        return double.tryParse((await _engine.getProperty(name)).trim());
      } on Object {
        return null;
      }
    }

    final delay = heardNowDelay(
      position: await number('time-pos'),
      lineStart: await number('sub-start'),
    );
    if (delay != null) {
      await setSubtitleDelay(delay);
      return delay;
    }
    await _engine.command(['sub-step', '1']);
    return number('sub-delay');
  }

  /// Where mpv's subtitle track [id] comes from (`track-list`): a file
  /// loaded on top of the video, or a stream inside it, and whether it is
  /// drawn from pictures (PGS, VobSub). Null when mpv lists no such track.
  Future<MpvSubtitleSource?> subtitleSource(int id) async {
    Future<String> prop(int i, String name) async =>
        (await _engine.getProperty('track-list/$i/$name')).trim();

    final count =
        int.tryParse((await _engine.getProperty('track-list/count')).trim()) ??
        0;
    for (var i = 0; i < count; i++) {
      if (await prop(i, 'type') != 'sub') continue;
      if (int.tryParse(await prop(i, 'id')) != id) continue;
      final file = await prop(i, 'external-filename');
      final codec = await prop(i, 'codec');
      return (
        external: await prop(i, 'external') == 'yes',
        file: file.isEmpty ? null : file,
        ffIndex: int.tryParse(await prop(i, 'ff-index')),
        image: await prop(i, 'image') == 'yes',
        codec: codec.isEmpty ? null : codec,
      );
    }
    return null;
  }

  Future<void> setSubtitleSize(int size) =>
      _engine.setProperty('sub-font-size', size.toString());

  Future<void> setSubtitleColor(String hex) =>
      _engine.setProperty('sub-color', hex);

  Future<void> setSubtitleOutline(double size) =>
      _engine.setProperty('sub-border-size', size.toString());

  Future<void> setSubtitleBackground(String hexWithAlpha) async {
    await _engine.setProperty('sub-back-color', hexWithAlpha);
    await _engine.setProperty('sub-border-style', 'opaque-box');
  }

  Future<void> setSubtitlePosition(int pos) =>
      _engine.setProperty('sub-pos', pos.toString());

  Future<void> setAssStyleOverride(bool override) =>
      _engine.setProperty('sub-ass-override', override ? 'force' : 'no');

  Future<void> setZoomMode(ZoomMode mode) async {
    switch (mode) {
      case ZoomMode.original:
        await _engine.setProperty('keepaspect', 'yes');
        await _engine.setProperty('panscan', '0');
      case ZoomMode.fill:
        await _engine.setProperty('keepaspect', 'yes');
        await _engine.setProperty('panscan', '1.0');
      case ZoomMode.stretch:
        await _engine.setProperty('keepaspect', 'no');
        await _engine.setProperty('panscan', '0');
    }
  }

  /// Applies the Modify colors values (docs/04). Native properties on
  /// Windows; on Linux a `vf` filter that is attached only while a value
  /// differs from its default and removed (`vf=""`) once all are reset.
  Future<void> setColors(VideoColors colors) async {
    switch (colorBackend) {
      case ColorBackend.native:
        for (final MapEntry(:key, :value) in nativeColorProperties(
          colors,
        ).entries) {
          await _engine.setProperty(key, value);
        }
      case ColorBackend.filter:
        final from = _applied;
        if (colors == from) return;
        _applied = colors;
        _colorSync?.cancel();
        if (colors.isDefault || from.isDefault) {
          // Attach or remove the whole filter.
          _inOption = colors;
          await _engine.setProperty('vf', colorFilter(colors));
          return;
        }
        for (final command in colorFilterCommands(from, colors)) {
          await _engine.command(command);
        }
        _colorSync = Timer(colorSyncDelay, _syncColorOption);
    }
  }

  Future<void> _syncColorOption() async {
    if (_applied == _inOption) return;
    _inOption = _applied;
    await _engine.setProperty('vf', colorFilter(_applied));
  }

  /// Applies the 10-band equalizer plus preamp as the mpv `af` filter
  /// (docs/04 — Equalizer). With [preampByVolume] (Windows, whose libmpv
  /// has no lavfi `volume` filter) the preamp scales the volume instead.
  Future<void> setEqualizer(List<double> bands, double preamp) async {
    if (bands.length != eqBandCount) {
      return;
    }
    final filter = buildEqFilter(
      bands: bands,
      preamp: preamp,
      includePreamp: !preampByVolume,
    );
    await _engine.setProperty('af', filter);
    if (preampByVolume) {
      await _setPreamp(eqIsFlat(bands, preamp) ? 0 : preamp);
    }
  }

  Future<void> clearEqualizer() async {
    await _engine.setProperty('af', '');
    if (preampByVolume) await _setPreamp(0);
  }

  Future<void> _setPreamp(double db) async {
    final factor = math.pow(10, db / 60).toDouble();
    if (factor == _preampFactor) return;
    _preampFactor = factor;
    await _engine.setVolume(_volume * factor);
  }

  Future<void> next() => _engine.command(['playlist-next', 'weak']);
  Future<void> previous() => _engine.command(['playlist-prev', 'weak']);

  Future<void> screenshot() => _engine.command(['screenshot']);

  /// Saves the current video frame, without subtitles or OSD, to [path].
  /// mpv picks the image format from the file extension.
  Future<void> screenshotToFile(String path) =>
      _engine.command(['screenshot-to-file', path, 'video']);

  Future<void> frameStep() => _engine.command(['frame-step']);
  Future<void> frameBackStep() => _engine.command(['frame-back-step']);

  Future<void> dispose() {
    _colorSync?.cancel();
    return _engine.dispose();
  }
}

/// `0.035`, `-0.465`: seconds to the millisecond, no trailing zeros.
String _seconds(double value) {
  final text = value.toStringAsFixed(3);
  return text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
}

/// Color backend for this platform (docs/04): native on Windows, the
/// `vf` filter elsewhere. macOS is not verified yet and uses the filter.
ColorBackend defaultColorBackend() =>
    Platform.isWindows ? ColorBackend.native : ColorBackend.filter;

/// Zoom mode for the video (docs/04 — Zoom).
enum ZoomMode { original, fill, stretch }

/// Provides a PlayerService over the active PlayerEngine.
@Riverpod(keepAlive: true)
PlayerService playerService(Ref ref) {
  final engine = ref.watch(playerEngineProvider);
  return PlayerService(engine);
}

/// One output mpv can play to: its `name` for `audio-device` and the
/// `description` people read.
typedef AudioDevice = ({String name, String description});

/// mpv's `audio-device-list` (JSON) as [AudioDevice]s, `auto` first and
/// each name once. Anything that isn't that list gives none.
List<AudioDevice> parseAudioDevices(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    return const [];
  }
  if (decoded is! List) return const [];
  final seen = <String>{};
  final devices = <AudioDevice>[];
  for (final item in decoded) {
    if (item is! Map) continue;
    final name = item['name'];
    if (name is! String || name.isEmpty || !seen.add(name)) continue;
    final description = item['description'];
    devices.add((
      name: name,
      description: description is String && description.isNotEmpty
          ? description
          : name,
    ));
  }
  return [
    ...devices.where((d) => d.name == 'auto'),
    ...devices.where((d) => d.name != 'auto'),
  ];
}

/// The `sub-delay` that makes a line that starts at [lineStart] (its time
/// in the subtitle file, as mpv's `sub-start` gives it, before any delay)
/// show at [position]. Null when no line is on screen.
double? heardNowDelay({required double? position, required double? lineStart}) {
  if (position == null || lineStart == null) return null;
  return ((position - lineStart) * 1000).round() / 1000;
}
