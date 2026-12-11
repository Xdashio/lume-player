import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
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
}
