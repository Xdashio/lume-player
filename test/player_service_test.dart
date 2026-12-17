import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/video_colors.dart';
import 'package:media_kit/media_kit.dart';
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

/// docs/10: the control table in docs/04 is the test case list.
/// Each PlayerService action must produce exactly these engine calls.
void main() {
  late FakeEngine engine;
  late PlayerService service;

  setUp(() {
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
    service = PlayerService(engine);
  });

  tearDown(() => engine.dispose());

  String calls() => engine.calls.map((c) => c.toString()).join('; ');

  final cases = <String, (Future<void> Function(PlayerService), String)>{
    'open': (
      (s) => s.open(['/a.mkv', '/b.mkv'], index: 1),
      'open([[/a.mkv, /b.mkv], 1])',
    ),
    'play': ((s) => s.play(), 'play([])'),
    'pause': ((s) => s.pause(), 'pause([])'),
    'seek': (
      (s) => s.seek(const Duration(seconds: 42)),
      'seek([0:00:42.000000])',
    ),
    'seekRelative +10': (
      (s) => s.seekRelative(10),
      'command([[seek, 10, relative]])',
    ),
    'seekRelative -10': (
      (s) => s.seekRelative(-10),
      'command([[seek, -10, relative]])',
    ),
    'setVolume': ((s) => s.setVolume(80), 'setVolume([80.0])'),
    'mute on': ((s) => s.setMute(true), 'setProperty([mute, yes])'),
    'mute off': ((s) => s.setMute(false), 'setProperty([mute, no])'),
    'setRate': ((s) => s.setRate(1.5), 'setRate([1.5])'),
    'audio track': ((s) => s.setAudioTrack(2), 'setAudioTrack([2])'),
    'subtitle off': (
      (s) => s.setSubtitleTrack(null),
      'setSubtitleTrack([null])',
    ),
    'subtitles hidden': (
      (s) => s.setSubtitleVisibility(false),
      'setProperty([sub-visibility, no])',
    ),
    'load subtitle file': (
      (s) => s.addSubtitleFile('/a.srt'),
      'command([[sub-add, /a.srt, select]])',
    ),
    'subtitle offset': (
      (s) => s.setSubtitleDelay(-0.5),
      'setProperty([sub-delay, -0.5])',
    ),
    'audio delay 0 keeps the pipeline offset': (
      (s) => s.setAudioDelay(0),
      'setProperty([audio-delay, 0.035])',
    ),
    'audio delay -500 ms': (
      (s) => s.setAudioDelay(-500),
      'setProperty([audio-delay, -0.465])',
    ),
    'audio delay +1000 ms': (
      (s) => s.setAudioDelay(1000),
      'setProperty([audio-delay, 1.035])',
    ),
    'zoom original': (
      (s) => s.setZoomMode(ZoomMode.original),
      'setProperty([keepaspect, yes]); setProperty([panscan, 0])',
    ),
    'zoom fill': (
      (s) => s.setZoomMode(ZoomMode.fill),
      'setProperty([keepaspect, yes]); setProperty([panscan, 1.0])',
    ),
    'zoom stretch': (
      (s) => s.setZoomMode(ZoomMode.stretch),
      'setProperty([keepaspect, no]); setProperty([panscan, 0])',
    ),
    'screenshot': ((s) => s.screenshot(), 'command([[screenshot]])'),
    'next': ((s) => s.next(), 'command([[playlist-next, weak]])'),
    'previous': ((s) => s.previous(), 'command([[playlist-prev, weak]])'),
  };

  for (final MapEntry(key: name, value: (action, expected)) in cases.entries) {
    test('$name → $expected', () async {
      await action(service);
      expect(calls(), expected);
    });
  }

  group('colors (docs/04)', () {
    test('Linux: the filter is attached once, changed in place, and '
        'removed at defaults', () async {
      final linux = PlayerService(
        engine,
        colorBackend: ColorBackend.filter,
        colorSyncDelay: const Duration(milliseconds: 1),
      );
      const filter0 =
          '@lumecolors:lavfi=[eq=brightness=-0.2:contrast=1:saturation=1,'
          'hue=h=0]';
      const filter90 =
          '@lumecolors:lavfi=[eq=brightness=-0.2:contrast=1:saturation=1,'
          'hue=h=90]';
      await linux.setColors(const VideoColors());
      expect(calls(), isEmpty);
      await linux.setColors(const VideoColors(brightness: -20));
      await linux.setColors(const VideoColors(brightness: -20));
      await linux.setColors(const VideoColors(brightness: -20, hue: 90));
      expect(
        calls(),
        'setProperty([vf, $filter0]); '
        'command([[vf-command, lumecolors, h, 90, hue]])',
      );
      // Once the sliders are still, the vf option catches up so mpv
      // rebuilds the filter with the latest values (e.g. for the next file).
      engine.clearCalls();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(calls(), 'setProperty([vf, $filter90])');
      engine.clearCalls();
      await linux.setColors(const VideoColors());
      expect(calls(), 'setProperty([vf, ])');
    });

    test(
      'Linux: removing the filter cancels a pending option update',
      () async {
        final linux = PlayerService(
          engine,
          colorBackend: ColorBackend.filter,
          colorSyncDelay: const Duration(milliseconds: 1),
        );
        await linux.setColors(const VideoColors(hue: 10));
        await linux.setColors(const VideoColors(hue: 20));
        await linux.setColors(const VideoColors());
        engine.clearCalls();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(calls(), isEmpty);
      },
    );

    test('Windows: the four native properties, neutral 0', () async {
      final windows = PlayerService(engine, colorBackend: ColorBackend.native);
      await windows.setColors(
        const VideoColors(
          brightness: 30,
          contrast: 150,
          saturation: 0,
          hue: -45,
        ),
      );
      expect(
        calls(),
        'setProperty([brightness, 30]); setProperty([contrast, 50]); '
        'setProperty([saturation, -100]); setProperty([hue, -45])',
      );
    });

    test('native on Windows, the filter elsewhere', () {
      expect(
        defaultColorBackend(),
        Platform.isWindows ? ColorBackend.native : ColorBackend.filter,
      );
    });
  });

  group('equalizer preamp', () {
    final bands = <double>[6, 6, 4, 2, 0, 0, 0, 0, 0, 0];

    test('a lavfi volume stage carries the preamp where mpv has one', () async {
      final linux = PlayerService(engine, preampByVolume: false);
      await linux.setEqualizer(bands, -6);
      expect(calls(), contains('volume=-6dB'));
      expect(calls(), isNot(contains('setVolume')));
    });

    test('without the volume filter (Windows) the preamp scales the volume '
        'and readings come back without it', () async {
      final windows = PlayerService(engine, preampByVolume: true);
      final readings = <double>[];
      final sub = windows.events.listen(
        (e) => e.whenOrNullCustom(volume: readings.add),
      );
      await windows.setVolume(80);
      await windows.setEqualizer(bands, -6);
      // mpv's software volume is cubic: -6 dB is 10^(-6/60) on the volume.
      final scaled = 80 * math.pow(10, -6 / 60);
      final sent = engine.calls
          .where((c) => c.method == 'setVolume')
          .map((c) => c.args.single! as double)
          .toList();
      expect(sent.first, 80);
      expect(sent.last, closeTo(scaled, 1e-9));
      expect(calls(), isNot(contains('volume=')));

      await windows.setVolume(50);
      expect(
        engine.calls.last.args.single! as double,
        closeTo(50 * math.pow(10, -6 / 60), 1e-9),
      );

      engine.emit(EngineEvent.volume(50 * math.pow(10, -6 / 60).toDouble()));
      await pumpEventQueue();
      expect(readings.single, closeTo(50, 1e-9));

      await windows.clearEqualizer();
      expect(engine.calls.last.args.single! as double, closeTo(50, 1e-9));
      await sub.cancel();
    });
  });
}
