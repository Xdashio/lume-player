/// Lines subtitles up with the speech in a video's sound (P4-06, the
/// Quick sync): the method of ffsubsync, written for Lume.
///
/// 1. ffmpeg turns the audio into 8 kHz mono, band-passed to the voice
///    range, and [SpeechDetector] marks each 10 ms window as speech or not.
/// 2. [parseCues] reads when each subtitle line shows.
/// 3. [alignCues] slides the lines over the speech and keeps the shift
///    where most of their time falls on speech. It also tries the usual
///    frame rate mismatches (a 25 fps subtitle on a 23.976 fps video
///    drifts by a minute an hour), and says how sure it is.
/// 4. [retimeSubtitles] writes the new times into the subtitle text,
///    leaving everything else in the file as it was.
///
/// Everything here is pure; SyncService runs ffmpeg and the files.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:meta/meta.dart';

/// Samples per second ffmpeg hands over.
const speechSampleRate = 8000;

/// Samples ffmpeg writes at a time: two seconds of sound.
const speechBlock = speechSampleRate * 2;

/// Length of one speech window.
const speechWindow = Duration(milliseconds: 10);

const _samplesPerWindow = speechSampleRate ~/ 100;

/// Which of a film's channels Quick sync listens to.
enum SpeechChannels {
  /// Every channel mixed to one: stereo and mono sound.
  all,

  /// The centre channel alone: films put the dialogue there, away from
  /// the music and effects.
  centre,

  /// The front channels mixed: for 5.1 files whose dialogue is not on the
  /// centre (a stereo mix stored as 5.1, a mislabelled layout).
  frontMix,
}

/// ffmpeg arguments that write [video]'s audio stream [audioIndex] (or its
/// first) to stdout as raw 16-bit 8 kHz mono, kept to the voice band,
/// from the [channels] asked for.
///
/// The sound starts at [from] seconds on the file's own clock, the
/// player's 0:00: what comes before (the encoder's lead-in that AAC and
/// Opus add, often 20 to 70 ms) is dropped, or every match would land
/// that much late.
List<String> speechAudioArgs(
  String video, {
  int? audioIndex,
  SpeechChannels channels = SpeechChannels.all,
  double from = 0,
}) => [
  '-nostdin',
  '-loglevel',
  'error',
  '-copyts',
  '-i',
  video,
  '-map',
  '0:a:${audioIndex ?? 0}?',
  '-vn',
  '-sn',
  '-dn',
  if (channels == SpeechChannels.all) ...['-ac', '1'],
  '-af',
  [
    'atrim=start=${from.toStringAsFixed(6)}',
    ?switch (channels) {
      SpeechChannels.all => null,
      SpeechChannels.centre => 'pan=mono|c0=FC',
      SpeechChannels.frontMix => 'pan=mono|c0=0.4*FL+0.4*FR+0.4*FC',
    },
    'highpass=f=250',
    'lowpass=f=3400',
    // Hand the sound over in blocks of [speechBlock] samples rather than
    // one small frame at a time (~340 bytes, ~125k reads for a 45 min
    // film): each piece costs a turn of the UI isolate's event loop.
    'aresample=$speechSampleRate',
    'asetnsamples=n=$speechBlock:p=0',
  ].join(','),
  '-ar',
  '$speechSampleRate',
  '-f',
  's16le',
  '-acodec',
  'pcm_s16le',
  'pipe:1',
];

/// Turns 16-bit samples into one speech flag per 10 ms window.
///
/// Speech stands out from what is under it: syllables rise well above
/// the level of the music and noise around them, and come and go several
/// times a second. A window counts as speech when it is clearly louder
/// than the recent floor (followed fast downwards, slowly upwards) and not
/// near silence for the whole film.
class SpeechDetector {
  final _energies = <double>[];
  final _carry = Int16List(_samplesPerWindow);
  int _carried = 0;
  int _odd = -1; // A byte left over from the last chunk.

  /// Windows seen so far.
  int get windows => _energies.length;

  /// Adds raw little-endian 16-bit sample bytes, in any chunk size.
  void addBytes(List<int> bytes) {
    var i = 0;
    if (_odd >= 0 && bytes.isNotEmpty) {
      _addSample(_toInt16(_odd | (bytes[0] << 8)));
      _odd = -1;
      i = 1;
    }
    for (; i + 1 < bytes.length; i += 2) {
      _addSample(_toInt16(bytes[i] | (bytes[i + 1] << 8)));
    }
    if (i < bytes.length) _odd = bytes[i];
  }

  static int _toInt16(int v) => v >= 0x8000 ? v - 0x10000 : v;

  void _addSample(int sample) {
    _carry[_carried++] = sample;
    if (_carried < _samplesPerWindow) return;
    _carried = 0;
    var sum = 0.0;
    for (final s in _carry) {
      sum += s * s;
    }
    final mean = sum / _samplesPerWindow / (32768.0 * 32768.0);
    _energies.add(10 * math.log(mean + 1e-10) / math.ln10);
  }

  /// One flag per window: 1 for speech.
  Uint8List speech() {
    final e = _energies;
    final out = Uint8List(e.length);
    if (e.isEmpty) return out;
    final sorted = List<double>.of(e)..sort();
    // Quieter than this is silence, whatever the floor does.
    final silence = math.max(sorted[(sorted.length * 0.2).floor()] + 6, -60);
    var floor = e.first;
    // dB per window the floor may rise: about 3 dB a second.
    const rise = 0.03;
    for (var i = 0; i < e.length; i++) {
      final v = e[i];
      floor = v < floor ? v : floor + rise;
      out[i] = v > floor + 9 && v > silence ? 1 : 0;
    }
    // Close the short gaps between syllables of one phrase (150 ms), so a
    // line reads as one stretch of speech, as its subtitle does.
    const bridge = 15;
    var lastOn = -bridge - 1;
    for (var i = 0; i < out.length; i++) {
      if (out[i] == 1) {
        if (i - lastOn > 1 && i - lastOn <= bridge) {
          for (var k = lastOn + 1; k < i; k++) {
            out[k] = 1;
          }
        }
        lastOn = i;
      }
    }
    return out;
  }
}

/// When one subtitle line shows.
typedef Cue = ({Duration start, Duration end});

final _arrow = RegExp(
  r'((?:\d+:)?\d{1,2}:\d{2}[,.]\d{1,3})\s*-->\s*((?:\d+:)?\d{1,2}:\d{2}[,.]\d{1,3})',
);
final _assDialogue = RegExp(
  r'^(\s*Dialogue:\s*[^,]*,\s*)(\d+:\d{2}:\d{2}\.\d{1,3})(\s*,\s*)(\d+:\d{2}:\d{2}\.\d{1,3})',
);

/// The lines of an SRT, WebVTT or ASS/SSA [text], in file order. Lines
/// with no length are left out.
List<Cue> parseCues(String text) {
  final cues = <Cue>[];
  for (final line in const LineSplitter().convert(text)) {
    final arrow = _arrow.firstMatch(line);
    final ass = arrow == null ? _assDialogue.firstMatch(line) : null;
    final from = arrow?.group(1) ?? ass?.group(2);
    final to = arrow?.group(2) ?? ass?.group(4);
    if (from == null || to == null) continue;
    final start = _parseTime(from);
    final end = _parseTime(to);
    if (start == null || end == null || end <= start) continue;
    cues.add((start: start, end: end));
  }
  return cues;
}

Duration? _parseTime(String text) {
  final parts = text.split(RegExp('[:,.]'));
  if (parts.length < 3) return null;
  final fraction = parts.last;
  final numbers = parts.sublist(0, parts.length - 1).map(int.tryParse);
  if (numbers.any((n) => n == null)) return null;
  final hms = numbers.cast<int>().toList();
  final hours = hms.length == 3 ? hms[0] : 0;
  final minutes = hms[hms.length - 2];
  final seconds = hms.last;
  // ASS counts centiseconds, SRT and WebVTT milliseconds.
  final ms = int.tryParse(fraction.padRight(3, '0').substring(0, 3));
  if (ms == null) return null;
  return Duration(
    hours: hours,
    minutes: minutes,
    seconds: seconds,
    milliseconds: ms,
  );
}

/// Subtitle frame rates mismatch in a few known ways (a subtitle made for
/// a 25 fps release on a 23.976 fps video, and so on). A subtitle time t
/// moves to t × ratio + offset.
const frameRateRatios = <double>[
  1,
  25 / 23.976,
  23.976 / 25,
  25 / 24,
  24 / 25,
  24 / 23.976,
  23.976 / 24,
  30 / 29.97,
  29.97 / 30,
  29.97 / 25,
  25 / 29.97,
];

/// The best fit of the lines to the speech.
class Alignment {
  const Alignment({
    required this.ratio,
    required this.offset,
    required this.confidence,
    required this.margin,
    required this.overlapBefore,
    required this.overlapAfter,
  });

  /// Frame rate correction: 1 when none was needed.
  final double ratio;

  /// Shift applied after [ratio] (positive: lines show later).
  final Duration offset;

  /// How far the winning fit stands out from all the others, in standard
  /// deviations. Below [minConfidence] the fit is a guess.
  final double confidence;

  /// How many times further the best fit stands above the average than
  /// the next best fit 2 s or more away.
  final double margin;

  /// Share of the lines' time that falls on speech, before and after.
  final double overlapBefore;
  final double overlapAfter;

  /// Whether this fit can be trusted.
  bool get confident =>
      confidence >= minConfidence &&
      margin >= minMargin &&
      overlapAfter >= overlapBefore - 0.02;

  /// Why [confident] is false, for the log; empty when it is true.
  String get doubt => [
    if (confidence < minConfidence) 'confidence under $minConfidence',
    if (margin < minMargin) 'margin under $minMargin',
    if (overlapAfter < overlapBefore - 0.02) 'less overlap than before',
  ].join(', ');

  /// This fit with [extra] added to its shift.
  Alignment shiftedBy(Duration extra) => Alignment(
    ratio: ratio,
    offset: offset + extra,
    confidence: confidence,
    margin: margin,
    overlapBefore: overlapBefore,
    overlapAfter: overlapAfter,
  );

  /// [t] moved by this fit.
  Duration apply(Duration t) => Duration(
    microseconds: (t.inMicroseconds * ratio).round() + offset.inMicroseconds,
  );

  @override
  String toString() =>
      'Alignment(ratio: ${ratio.toStringAsFixed(5)}, offset: $offset, '
      'confidence: ${confidence.toStringAsFixed(1)}, '
      'margin: ${margin.toStringAsFixed(2)}, '
      'overlap: ${overlapBefore.toStringAsFixed(2)} -> '
      '${overlapAfter.toStringAsFixed(2)})';
}

/// How many standard deviations the best fit must stand out by. Wrong
/// subtitles (another film, another cut) stay well under it in tests;
/// right ones, however far off, land far above.
const minConfidence = 4.0;

/// How far the best fit must stand above the next best one.
const minMargin = 1.3;

/// Most of a line's end that is treated as reading time, not speech.
const _lingerCapMs = 500;

/// Furthest shift searched, each way.
const maxSyncOffset = Duration(minutes: 10);

/// Finds the frame rate ratio and shift that put most of [cues]' time on
/// [speech] (one flag per 10 ms window).
///
/// Each line adds +1 for every window of it on speech and −1 for every
/// window on silence (as ffsubsync scores). Sums over a line come from a
/// running total, so a shift costs one step per line. Shifts are tried
/// 100 ms apart over ±[maxOffset], then 10 ms apart around the best.
Alignment alignCues(
  Uint8List speech,
  List<Cue> cues, {
  Duration maxOffset = maxSyncOffset,
  List<double> ratios = frameRateRatios,
}) {
  final n = speech.length;
  // prefix[i]: Σ over windows < i of (+1 speech, −1 not).
  final prefix = Int32List(n + 1);
  for (var i = 0; i < n; i++) {
    prefix[i + 1] = prefix[i] + (speech[i] == 1 ? 1 : -1);
  }
  int at(int i) => i <= 0
      ? 0
      : i >= n
      ? prefix[n] -
            (i - n) // Past the end counts as silence.
      : prefix[i];

  final reach = maxOffset.inMilliseconds ~/ 10;
  final starts = Int32List(cues.length);
  final ends = Int32List(cues.length);

  double score(int shift) {
    var sum = 0;
    for (var c = 0; c < starts.length; c++) {
      final s = starts[c] + shift;
      final e = ends[c] + shift;
      // A line pushed before the film starts counts as silence there.
      final before = s < 0 ? -((e < 0 ? e : 0) - s) : 0;
      sum += at(e) - at(s) + before;
    }
    return sum.toDouble();
  }

  Alignment? best;
  var bestOverall = double.negativeInfinity;
  for (final ratio in ratios) {
    for (var c = 0; c < cues.length; c++) {
      final start = cues[c].start.inMilliseconds;
      final end = cues[c].end.inMilliseconds;
      // A line stays up a little after the words end, so it can be read.
      // Score only its speaking part, or the fit lands that much early.
      final linger = math.min(_lingerCapMs, (end - start) * 0.25);
      starts[c] = (start * ratio / 10).round();
      ends[c] = ((end - linger) * ratio / 10).round();
    }
    // Coarse: every 100 ms.
    final coarse = <double>[];
    var bestShift = 0;
    var bestScore = double.negativeInfinity;
    for (var shift = -reach; shift <= reach; shift += 10) {
      final v = score(shift);
      coarse.add(v);
      if (v > bestScore) {
        bestScore = v;
        bestShift = shift;
      }
    }
    // Fine: every 10 ms around it.
    for (var shift = bestShift - 10; shift <= bestShift + 10; shift++) {
      final v = score(shift);
      if (v > bestScore) {
        bestScore = v;
        bestShift = shift;
      }
    }
    final mean = coarse.reduce((a, b) => a + b) / coarse.length;
    var variance = 0.0;
    for (final v in coarse) {
      variance += (v - mean) * (v - mean);
    }
    final sd = math.sqrt(variance / coarse.length);
    final confidence = sd == 0 ? 0.0 : (bestScore - mean) / sd;
    // Ratios near 1 score almost alike over a short stretch; a frame rate
    // fix is only taken when it fits clearly better than none.
    final better = ratio == 1
        ? bestScore > bestOverall
        : bestScore > bestOverall + bestOverall.abs() * 0.02;
    if (best == null || better) {
      bestOverall = bestScore;
      // The next best fit at least 2 s away: a right fit stands alone, a
      // wrong subtitle has many near-equal ones.
      final peak = (bestShift + reach) ~/ 10;
      var runnerUp = double.negativeInfinity;
      for (var k = 0; k < coarse.length; k++) {
        if ((k - peak).abs() > 20 && coarse[k] > runnerUp) runnerUp = coarse[k];
      }
      final margin = runnerUp <= mean
          ? double.infinity
          : (bestScore - mean) / (runnerUp - mean);
      best = Alignment(
        ratio: ratio,
        offset: Duration(milliseconds: bestShift * 10),
        confidence: confidence,
        margin: margin,
        overlapBefore: 0,
        overlapAfter: 0,
      );
    }
  }
  if (best == null) {
    return const Alignment(
      ratio: 1,
      offset: Duration.zero,
      confidence: 0,
      margin: 0,
      overlapBefore: 0,
      overlapAfter: 0,
    );
  }
  final offset = best.offset + _onsetNudge(speech, cues, best);
  final found = Alignment(
    ratio: best.ratio,
    offset: offset,
    confidence: best.confidence,
    margin: best.margin,
    overlapBefore: 0,
    overlapAfter: 0,
  );
  return Alignment(
    ratio: found.ratio,
    offset: found.offset,
    confidence: found.confidence,
    margin: found.margin,
    overlapBefore: speechOverlap(speech, cues, (t) => t),
    overlapAfter: speechOverlap(speech, cues, found.apply),
  );
}

/// The overlap score is flat for a few windows where every line sits
/// inside its speech, so the last step lines the starts up with where
/// speech begins: the middle of how far each moved line is from the
/// nearest start of speech within 300 ms. Zero when too few lines have one.
Duration _onsetNudge(Uint8List speech, List<Cue> cues, Alignment fit) {
  final onsets = <int>[
    for (var i = 0; i < speech.length; i++)
      if (speech[i] == 1 && (i == 0 || speech[i - 1] == 0)) i,
  ];
  if (onsets.isEmpty) return Duration.zero;
  final gaps = <int>[];
  for (final cue in cues) {
    final start = fit.apply(cue.start).inMilliseconds ~/ 10;
    // First onset at or after start, then compare with the one before.
    var lo = 0;
    var hi = onsets.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (onsets[mid] < start) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    int? nearest;
    for (final k in [lo - 1, lo]) {
      if (k < 0 || k >= onsets.length) continue;
      final gap = onsets[k] - start;
      if (gap.abs() <= 30 && (nearest == null || gap.abs() < nearest.abs())) {
        nearest = gap;
      }
    }
    if (nearest != null) gaps.add(nearest);
  }
  if (gaps.length < cues.length * 0.3) return Duration.zero;
  gaps.sort();
  return Duration(milliseconds: gaps[gaps.length ~/ 2] * 10);
}

/// Share of [cues]' time (after [move]) that falls on [speech].
double speechOverlap(
  Uint8List speech,
  List<Cue> cues,
  Duration Function(Duration) move,
) {
  var on = 0;
  var all = 0;
  for (final cue in cues) {
    final s = move(cue.start).inMilliseconds ~/ 10;
    final e = move(cue.end).inMilliseconds ~/ 10;
    for (var i = s; i < e; i++) {
      all++;
      if (i >= 0 && i < speech.length && speech[i] == 1) on++;
    }
  }
  return all == 0 ? 0 : on / all;
}

/// [text] with every SRT, WebVTT and ASS/SSA time moved by [move]. Only
/// the times change; numbering, styles, text and line ends stay.
String retimeSubtitles(String text, Duration Function(Duration) move) {
  final lines = text.split('\n');
  for (var i = 0; i < lines.length; i++) {
    final line = lines[i];
    final arrow = _arrow.firstMatch(line);
    if (arrow != null) {
      final from = _parseTime(arrow.group(1)!);
      final to = _parseTime(arrow.group(2)!);
      if (from == null || to == null) continue;
      final vtt = !arrow.group(1)!.contains(',');
      lines[i] = line.replaceRange(
        arrow.start,
        arrow.end,
        '${_formatTime(move(from), vtt: vtt)} --> '
        '${_formatTime(move(to), vtt: vtt)}',
      );
      continue;
    }
    final ass = _assDialogue.firstMatch(line);
    if (ass != null) {
      final from = _parseTime(ass.group(2)!);
      final to = _parseTime(ass.group(4)!);
      if (from == null || to == null) continue;
      lines[i] = line.replaceRange(
        ass.start,
        ass.end,
        '${ass.group(1)}${_formatAss(move(from))}'
        '${ass.group(3)}${_formatAss(move(to))}',
      );
    }
  }
  return lines.join('\n');
}

String _two(int v) => v.toString().padLeft(2, '0');

String _formatTime(Duration t, {required bool vtt}) {
  final ms = t.isNegative ? 0 : t.inMilliseconds;
  final h = ms ~/ 3600000;
  final m = ms ~/ 60000 % 60;
  final s = ms ~/ 1000 % 60;
  final f = (ms % 1000).toString().padLeft(3, '0');
  return '${_two(h)}:${_two(m)}:${_two(s)}${vtt ? '.' : ','}$f';
}

String _formatAss(Duration t) {
  final cs = t.isNegative ? 0 : (t.inMilliseconds / 10).round();
  final h = cs ~/ 360000;
  final m = cs ~/ 6000 % 60;
  final s = cs ~/ 100 % 60;
  return '$h:${_two(m)}:${_two(s)}.${_two(cs % 100)}';
}

/// A subtitle file's text and how it was stored, so it can be written back
/// the same way: UTF-8 (with or without a byte order mark) or, when the
/// bytes aren't UTF-8, a single-byte code page such as Windows-1252.
@immutable
class SubtitleText {
  const SubtitleText._(this.text, {required this.bom, required this.utf8});

  /// Reads [bytes] as UTF-8 when they are, else as Latin-1. Latin-1 maps
  /// each byte to one character and back, so any code page survives the
  /// trip; only the times, which are ASCII, are changed.
  factory SubtitleText.decode(List<int> bytes) {
    final bom =
        bytes.length >= 3 &&
        bytes[0] == 0xEF &&
        bytes[1] == 0xBB &&
        bytes[2] == 0xBF;
    final body = bom ? bytes.sublist(3) : bytes;
    try {
      return SubtitleText._(
        const Utf8Decoder().convert(body),
        bom: bom,
        utf8: true,
      );
    } on FormatException {
      return SubtitleText._(latin1.decode(body), bom: bom, utf8: false);
    }
  }

  final String text;
  final bool bom;
  final bool utf8;

  /// [newText] stored the way the original was.
  List<int> encode(String newText) => [
    if (bom) ...[0xEF, 0xBB, 0xBF],
    ...(utf8 ? const Utf8Encoder().convert(newText) : latin1.encode(newText)),
  ];
}
