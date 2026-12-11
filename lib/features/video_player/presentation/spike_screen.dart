import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// Debug-only throwaway route for P0-04 engine verification.
class SpikeScreen extends StatefulWidget {
  const SpikeScreen({super.key});

  @override
  State<SpikeScreen> createState() => _SpikeScreenState();
}

class _SpikeScreenState extends State<SpikeScreen> {
  late final Player _player;
  late final VideoController _controller;
  late final TextEditingController _pathController;
  final GlobalKey _videoBoundaryKey = GlobalKey();

  final List<StreamSubscription<dynamic>> _subs = [];
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _volume = 100;
  Tracks _tracks = const Tracks();

  String _trackListJson = 'Press "Dump track-list" after opening a file.';
  String _logOutput = '';
  bool _runningProbe = false;

  static const _autoRunProbe = bool.fromEnvironment('SPIKE_AUTO_PROBE');

  @override
  void initState() {
    super.initState();
    final defaultPath = '${Directory.current.path}/test-media/multi.mkv';
    _pathController = TextEditingController(text: defaultPath);
    _player = Player(
      configuration: const PlayerConfiguration(logLevel: MPVLogLevel.warn),
    );
    _controller = VideoController(_player);

    _subs.addAll([
      _player.stream.log.listen((l) {
        _appendLog('mpv[${l.level}/${l.prefix}]: ${l.text.trim()}');
      }),
      _player.stream.playing.listen((v) {
        if (mounted) setState(() => _playing = v);
      }),
      _player.stream.position.listen((v) {
        if (mounted) setState(() => _position = v);
      }),
      _player.stream.duration.listen((v) {
        if (mounted) setState(() => _duration = v);
      }),
      _player.stream.volume.listen((v) {
        if (mounted) setState(() => _volume = v);
      }),
      _player.stream.tracks.listen((v) {
        if (mounted) setState(() => _tracks = v);
      }),
      _player.stream.error.listen((err) {
        _appendLog('mpv error: $err');
      }),
    ]);

    if (_autoRunProbe) {
      unawaited(
        Future<void>.delayed(const Duration(milliseconds: 500), _runAutoProbe),
      );
    }
  }

  @override
  void dispose() {
    for (final sub in _subs) {
      unawaited(sub.cancel());
    }
    _pathController.dispose();
    unawaited(_player.dispose());
    super.dispose();
  }

  NativePlayer get _native => _player.platform! as NativePlayer;

  void _appendLog(String line) {
    debugPrint('[SPIKE] $line');
    if (!mounted) return;
    setState(() {
      _logOutput = _logOutput.isEmpty ? line : '$_logOutput\n$line';
    });
  }

  Future<void> _openCurrentPath() async {
    final path = _pathController.text.trim();
    if (path.isEmpty) return;
    _appendLog('Opening: $path');
    await _player.open(Media(path));
  }

  Future<void> _setProp(String name, String value) async {
    await _native.setProperty(name, value);
    final actual = await _native.getProperty(name);
    _appendLog('setProperty($name=$value) -> getProperty($name)=$actual');
  }

  Future<void> _setVolume300() async {
    await _native.setProperty('volume-max', '600');
    await _native.setProperty('volume', '300');
    final vmax = await _native.getProperty('volume-max');
    final vol = await _native.getProperty('volume');
    _appendLog('volume-max=$vmax, volume=$vol');
  }

  Future<void> _setZoom({
    required String keepaspect,
    required String panscan,
  }) async {
    await _native.setProperty('keepaspect', keepaspect);
    await _native.setProperty('panscan', panscan);
    final ka = await _native.getProperty('keepaspect');
    final ps = await _native.getProperty('panscan');
    _appendLog('zoom -> keepaspect=$ka, panscan=$ps');
  }

  Future<void> _addSidecarSub() async {
    final srtPath = '${Directory.current.path}/test-media/offset.srt';
    await _native.command(['sub-add', srtPath, 'select']);
    final sid = await _native.getProperty('sid');
    _appendLog('command([sub-add, $srtPath, select]) -> sid=$sid');
  }

  Future<void> _setEq() async {
    const eq =
        'lavfi=[volume=0dB,equalizer=f=31:t=o:w=1:g=6,'
        'equalizer=f=62:t=o:w=1:g=4,equalizer=f=125:t=o:w=1:g=2,'
        'equalizer=f=250:t=o:w=1:g=0,equalizer=f=500:t=o:w=1:g=0,'
        'equalizer=f=1000:t=o:w=1:g=0,equalizer=f=2000:t=o:w=1:g=0,'
        'equalizer=f=4000:t=o:w=1:g=0,equalizer=f=8000:t=o:w=1:g=0,'
        'equalizer=f=16000:t=o:w=1:g=-4]';
    await _native.setProperty('af', eq);
    final actual = await _native.getProperty('af');
    _appendLog('af=$actual');
  }

  Future<void> _dumpTrackList() async {
    final raw = await _native.getProperty('track-list');
    var formatted = raw;
    try {
      final decoded = jsonDecode(raw);
      formatted = const JsonEncoder.withIndent('  ').convert(decoded);
    } on FormatException {
      // Keep raw string if not valid JSON.
    }
    final typedAudio = _tracks.audio
        .map(
          (t) =>
              '${t.id}: lang=${t.language}, title=${t.title}, '
              'ch=${t.channelscount}, channels=${t.channels}',
        )
        .join(' | ');
    _appendLog('typed AudioTracks: $typedAudio');
    debugPrint('[SPIKE] track-list JSON:\n$formatted');
    if (mounted) {
      setState(() => _trackListJson = formatted);
    }
  }

  Future<({double r, double g, double b})?> _sampleVideoPixels() async {
    final boundary =
        _videoBoundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage();
    final bytes = await image.toByteData();
    image.dispose();
    if (bytes == null || bytes.lengthInBytes < 4) return null;

    var sumR = 0;
    var sumG = 0;
    var sumB = 0;
    var count = 0;
    // Sample a coarse grid across the frame to detect brightness/color shifts.
    final totalPixels = bytes.lengthInBytes ~/ 4;
    final step = (totalPixels ~/ 400).clamp(1, totalPixels);
    for (var px = 0; px < totalPixels; px += step) {
      final offset = px * 4;
      sumR += bytes.getUint8(offset);
      sumG += bytes.getUint8(offset + 1);
      sumB += bytes.getUint8(offset + 2);
      count++;
    }
    return (r: sumR / count, g: sumG / count, b: sumB / count);
  }

  Future<({double r, double g, double b})?> _sampleMpvScreenshot() async {
    final png = await _player.screenshot(format: 'image/png');
    if (png == null) return null;
    final codec = await ui.instantiateImageCodec(png);
    final frame = await codec.getNextFrame();
    final bytes = await frame.image.toByteData();
    frame.image.dispose();
    codec.dispose();
    if (bytes == null || bytes.lengthInBytes < 4) return null;

    var sumR = 0;
    var sumG = 0;
    var sumB = 0;
    var count = 0;
    final totalPixels = bytes.lengthInBytes ~/ 4;
    final step = (totalPixels ~/ 400).clamp(1, totalPixels);
    for (var px = 0; px < totalPixels; px += step) {
      final offset = px * 4;
      sumR += bytes.getUint8(offset);
      sumG += bytes.getUint8(offset + 1);
      sumB += bytes.getUint8(offset + 2);
      count++;
    }
    return (r: sumR / count, g: sumG / count, b: sumB / count);
  }

  Future<void> _runAutoProbe() async {
    if (_runningProbe) return;
    setState(() {
      _runningProbe = true;
      _logOutput = '';
    });
    try {
      await _openCurrentPath();
      // Wait for playback and first video frames.
      await Future<void>.delayed(const Duration(seconds: 2));
      await _player.pause();
      await Future<void>.delayed(const Duration(milliseconds: 300));

      // 1. Seek test
      await _player.seek(const Duration(seconds: 5));
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final posAfterSeek = await _native.getProperty('time-pos');
      _appendLog('seek(5s) -> time-pos=$posAfterSeek');

      // 2. Volume boost test
      await _setVolume300();
      await _player.setVolume(300);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final volAfterTyped300 = await _native.getProperty('volume');
      _appendLog('after player.setVolume(300) -> volume=$volAfterTyped300');
      await _player.setVolume(100);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      final volAfterTyped = await _native.getProperty('volume');
      _appendLog('after player.setVolume(100) -> volume=$volAfterTyped');

      // 3. Color property test: native vs vf=lavfi=[eq=...,hue=...]
      // Test while playing so mpv video output and Flutter texture update.
      await _player.play();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final baseScreen = await _sampleVideoPixels();
      final baseShot = await _sampleMpvScreenshot();
      _appendLog(
        'color baseline (playing): widget=$baseScreen mpvShot=$baseShot',
      );

      await _native.setProperty('brightness', '80');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final nativeB = await _native.getProperty('brightness');
      final nativeBScreen = await _sampleVideoPixels();
      final nativeBShot = await _sampleMpvScreenshot();
      _appendLog(
        'native brightness=$nativeB (playing): '
        'widget=$nativeBScreen mpvShot=$nativeBShot',
      );

      await _native.setProperty('contrast', '80');
      await _native.setProperty('saturation', '80');
      await _native.setProperty('hue', '80');
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final nativeC = await _native.getProperty('contrast');
      final nativeS = await _native.getProperty('saturation');
      final nativeH = await _native.getProperty('hue');
      final nativeAllScreen = await _sampleVideoPixels();
      final nativeAllShot = await _sampleMpvScreenshot();
      _appendLog(
        'native all (b=$nativeB,c=$nativeC,s=$nativeS,h=$nativeH): '
        'widget=$nativeAllScreen mpvShot=$nativeAllShot',
      );

      // Reset native colors
      await _native.setProperty('brightness', '0');
      await _native.setProperty('contrast', '0');
      await _native.setProperty('saturation', '0');
      await _native.setProperty('hue', '0');
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final resetScreen = await _sampleVideoPixels();
      final resetShot = await _sampleMpvScreenshot();
      _appendLog('after native reset: widget=$resetScreen mpvShot=$resetShot');

      // Test vf=lavfi=[eq=...,hue=...]
      await _native.setProperty(
        'vf',
        'lavfi=[eq=brightness=0.5:contrast=1.5:saturation=1.5,hue=h=90]',
      );
      await Future<void>.delayed(const Duration(milliseconds: 700));
      final vfActual = await _native.getProperty('vf');
      final vfScreen = await _sampleVideoPixels();
      final vfShot = await _sampleMpvScreenshot();
      _appendLog('vf=$vfActual (playing): widget=$vfScreen mpvShot=$vfShot');
      await _native.setProperty('vf', '');
      await _player.pause();
      await Future<void>.delayed(const Duration(milliseconds: 300));

      // 4. Zoom, sub-delay, sub-add, af equalizer
      await _setZoom(keepaspect: 'yes', panscan: '1.0');
      await _setZoom(keepaspect: 'no', panscan: '0');
      await _setZoom(keepaspect: 'yes', panscan: '0');
      await _setProp('sub-delay', '0.5');
      await _addSidecarSub();
      await _setEq();
      await _setProp('af', '');

      // 5. Dump track-list
      await _dumpTrackList();
      _appendLog('AUTO_PROBE_COMPLETE');
    } finally {
      if (mounted) setState(() => _runningProbe = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LumeColors.surface,
      body: Padding(
        padding: const EdgeInsets.all(LumeSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => context.go('/home'),
                  icon: const Icon(
                    Icons.arrow_back,
                    color: LumeColors.textPrimary,
                  ),
                  tooltip: 'Back to Home',
                ),
                const SizedBox(width: LumeSpacing.sm),
                Text(
                  'P0-04 Engine Spike',
                  style: LumeType.titleL.copyWith(
                    color: LumeColors.textPrimary,
                  ),
                ),
                const Spacer(),
                ElevatedButton(
                  onPressed: _runningProbe ? null : _runAutoProbe,
                  child: Text(
                    _runningProbe ? 'Running probe...' : 'Run All Probes',
                  ),
                ),
              ],
            ),
            const SizedBox(height: LumeSpacing.md),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _pathController,
                    style: LumeType.mono.copyWith(
                      color: LumeColors.textPrimary,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Media file path',
                      filled: true,
                      fillColor: LumeColors.tile,
                    ),
                  ),
                ),
                const SizedBox(width: LumeSpacing.sm),
                ElevatedButton(
                  onPressed: _openCurrentPath,
                  child: const Text('Open'),
                ),
                const SizedBox(width: LumeSpacing.sm),
                OutlinedButton(
                  onPressed: _player.playOrPause,
                  child: Text(_playing ? 'Pause' : 'Play'),
                ),
                const SizedBox(width: LumeSpacing.sm),
                OutlinedButton(
                  onPressed: () =>
                      _player.seek(_position - const Duration(seconds: 10)),
                  child: const Text('-10s'),
                ),
                const SizedBox(width: LumeSpacing.xs),
                OutlinedButton(
                  onPressed: () =>
                      _player.seek(_position + const Duration(seconds: 10)),
                  child: const Text('+10s'),
                ),
              ],
            ),
            const SizedBox(height: LumeSpacing.sm),
            Text(
              'Pos: ${_position.inSeconds}s / ${_duration.inSeconds}s  |  Vol: ${_volume.toStringAsFixed(0)}%',
              style: LumeType.mono.copyWith(color: LumeColors.textSecondary),
            ),
            const SizedBox(height: LumeSpacing.sm),
            Expanded(
              flex: 3,
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: ColoredBox(
                      color: LumeColors.bg,
                      child: RepaintBoundary(
                        key: _videoBoundaryKey,
                        child: Video(controller: _controller),
                      ),
                    ),
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.all(LumeSpacing.md),
                      decoration: BoxDecoration(
                        color: LumeColors.panel,
                        borderRadius: BorderRadius.circular(LumeRadius.md),
                        border: Border.all(color: LumeColors.panelBorder),
                      ),
                      child: SingleChildScrollView(
                        child: SelectableText(
                          _trackListJson,
                          style: LumeType.mono.copyWith(
                            color: LumeColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: LumeSpacing.md),
            Wrap(
              spacing: LumeSpacing.sm,
              runSpacing: LumeSpacing.sm,
              children: [
                OutlinedButton(
                  onPressed: _setVolume300,
                  child: const Text('volume-max=600 + volume=300'),
                ),
                OutlinedButton(
                  onPressed: () => _setProp('brightness', '50'),
                  child: const Text('brightness=50'),
                ),
                OutlinedButton(
                  onPressed: () => _setProp('contrast', '50'),
                  child: const Text('contrast=50'),
                ),
                OutlinedButton(
                  onPressed: () => _setProp('saturation', '50'),
                  child: const Text('saturation=50'),
                ),
                OutlinedButton(
                  onPressed: () => _setProp('hue', '50'),
                  child: const Text('hue=50'),
                ),
                OutlinedButton(
                  onPressed: () => _setProp(
                    'vf',
                    'lavfi=[eq=brightness=0.35:contrast=1.5:saturation=1.5]',
                  ),
                  child: const Text('vf=lavfi=[eq=...]'),
                ),
                OutlinedButton(
                  onPressed: () => _setProp('vf', ''),
                  child: const Text('Clear vf'),
                ),
                OutlinedButton(
                  onPressed: () => _setZoom(keepaspect: 'yes', panscan: '1.0'),
                  child: const Text('Zoom Fill (panscan=1)'),
                ),
                OutlinedButton(
                  onPressed: () => _setZoom(keepaspect: 'no', panscan: '0'),
                  child: const Text('Zoom Stretch (keepaspect=no)'),
                ),
                OutlinedButton(
                  onPressed: () => _setZoom(keepaspect: 'yes', panscan: '0'),
                  child: const Text('Zoom Original'),
                ),
                OutlinedButton(
                  onPressed: () => _setProp('sub-delay', '0.5'),
                  child: const Text('sub-delay=0.5'),
                ),
                OutlinedButton(
                  onPressed: _addSidecarSub,
                  child: const Text('sub-add offset.srt'),
                ),
                OutlinedButton(
                  onPressed: _setEq,
                  child: const Text('af=equalizer'),
                ),
                OutlinedButton(
                  onPressed: () => _setProp('af', ''),
                  child: const Text('Clear af'),
                ),
                OutlinedButton(
                  onPressed: _dumpTrackList,
                  child: const Text('Dump track-list'),
                ),
              ],
            ),
            const SizedBox(height: LumeSpacing.sm),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(LumeSpacing.sm),
                decoration: BoxDecoration(
                  color: LumeColors.tile,
                  borderRadius: BorderRadius.circular(LumeRadius.sm),
                ),
                child: SingleChildScrollView(
                  child: SelectableText(
                    _logOutput,
                    style: LumeType.mono.copyWith(
                      color: LumeColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
