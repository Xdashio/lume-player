/// Made-up dialogue for sync tests: when each line is spoken, and the
/// subtitles for it.
library;

import 'dart:math' as math;

String _two(int v) => v.toString().padLeft(2, '0');

String _time(double seconds) {
  final ms = (seconds * 1000).round();
  return '${_two(ms ~/ 3600000)}:${_two(ms ~/ 60000 % 60)}:'
      '${_two(ms ~/ 1000 % 60)},${(ms % 1000).toString().padLeft(3, '0')}';
}

/// [count] lines spoken over a scene, as (start, end) in seconds.
List<(double, double)> talk(int seed, {int count = 40}) {
  final random = math.Random(seed);
  var t = 5.0;
  return [
    for (var i = 0; i < count; i++)
      () {
        final start = t + 1 + random.nextDouble() * 7;
        final end = start + 0.8 + random.nextDouble() * 2.5;
        t = end;
        return (start, end);
      }(),
  ];
}

/// An SRT showing [spans] moved by [shift] seconds.
String srtOf(List<(double, double)> spans, {double shift = 0}) => [
  for (final (i, (a, b)) in spans.indexed)
    '${i + 1}\n${_time(a + shift)} --> ${_time(b + shift)}\nLine ${i + 1}\n',
].join('\n');
