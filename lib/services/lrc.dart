/// LRC lyrics: parsing time-stamped lines (docs/05 · LRCLIB).
///
/// Pure Dart. `parseLrc` is cheap for one song; `parseLrcInIsolate` runs it
/// off the UI isolate, as docs/05 asks.
library;

import 'dart:convert';
import 'dart:isolate';

/// One line of synced lyrics: when it starts and what it says. A line with
/// empty `text` marks a pause (players show a gap there).
typedef LyricLine = ({Duration time, String text});

/// `[mm:ss]`, `[mm:ss.x]`, `[mm:ss.xx]`, `[mm:ss.xxx]`, also with `:` before
/// the fraction (`[mm:ss:xx]`) and with hours (`[h:mm:ss.xx]`; hours need
/// the dot, as `[00:04:50]` is minutes, seconds and hundredths).
final _stamp = RegExp(
  r'^\[(?:(\d+):(?=\d+:\d{1,2}\.))?(\d+):(\d{1,2})(?:[.:](\d{1,3}))?\]',
);

/// `[key:value]` header tags such as `[ar:…]`, `[ti:…]`, `[offset:+500]`.
final _tag = RegExp(r'^\[([A-Za-z]+):([^\]]*)\]\s*$');

/// Enhanced-LRC word stamps inside a line: `<00:12.34>`.
final _wordStamp = RegExp(r'<\d+:\d{1,2}(?:[.:]\d{1,3})?>');

/// Whether [text] is LRC: at least one line starts with a time stamp.
/// Plain lyrics (an embedded tag without stamps) answer false.
bool isLrc(String text) {
  for (final raw in LineSplitter.split(text)) {
    if (_stamp.hasMatch(raw.trimLeft())) return true;
  }
  return false;
}

/// The lines of the LRC [text], sorted by time.
///
/// - A line may carry several stamps (`[00:12.00][00:45.30]Chorus`); it is
///   listed once for each.
/// - `[offset:±ms]` moves every line: a positive offset shows lines
///   sooner (LRC convention). Times never go below zero.
/// - Header tags, enhanced word stamps and lines that don't parse are
///   left out; a malformed line never stops the rest.
List<LyricLine> parseLrc(String text) {
  var offsetMs = 0;
  final lines = <({int ms, int order, String text})>[];
  var order = 0;
  for (final raw in LineSplitter.split(text)) {
    var rest = raw.trim();
    if (rest.isEmpty) continue;
    final tag = _tag.firstMatch(rest);
    if (tag != null && !_stamp.hasMatch(rest)) {
      if (tag.group(1)!.toLowerCase() == 'offset') {
        final value = int.tryParse(tag.group(2)!.trim().replaceFirst('+', ''));
        if (value != null) offsetMs = value;
      }
      continue;
    }
    final stamps = <int>[];
    while (true) {
      final m = _stamp.firstMatch(rest);
      if (m == null) break;
      final ms = _millis(m);
      if (ms != null) stamps.add(ms);
      rest = rest.substring(m.end).trimLeft();
    }
    if (stamps.isEmpty) continue;
    final words = rest
        .replaceAll(_wordStamp, '')
        .replaceAll(RegExp(r'\s+'), ' ');
    for (final ms in stamps) {
      lines.add((ms: ms, order: order++, text: words.trim()));
    }
  }
  lines.sort((a, b) {
    final byTime = a.ms.compareTo(b.ms);
    return byTime != 0 ? byTime : a.order.compareTo(b.order);
  });
  return [
    for (final line in lines)
      (
        time: Duration(milliseconds: (line.ms - offsetMs).clamp(0, 1 << 40)),
        text: line.text,
      ),
  ];
}

/// [parseLrc] on a background isolate.
Future<List<LyricLine>> parseLrcInIsolate(String text) =>
    Isolate.run(() => parseLrc(text));

/// The index of the line showing at [position]: the last line whose time
/// has come, or -1 before the first one.
int lineAt(List<LyricLine> lines, Duration position) {
  var low = 0;
  var high = lines.length - 1;
  var found = -1;
  while (low <= high) {
    final mid = (low + high) >> 1;
    if (lines[mid].time <= position) {
      found = mid;
      low = mid + 1;
    } else {
      high = mid - 1;
    }
  }
  return found;
}

/// The text of a lyrics file's [bytes]: UTF-8 (BOM or not), UTF-16 with a
/// byte order mark, else Latin-1 (older `.lrc` files are often not UTF-8).
String decodeLyricsFile(List<int> bytes) {
  if (bytes.length >= 2) {
    final le = bytes[0] == 0xFF && bytes[1] == 0xFE;
    final be = bytes[0] == 0xFE && bytes[1] == 0xFF;
    if (le || be) {
      return String.fromCharCodes([
        for (var i = 2; i + 1 < bytes.length; i += 2)
          if (le)
            bytes[i] | bytes[i + 1] << 8
          else
            bytes[i] << 8 | bytes[i + 1],
      ]);
    }
  }
  final hasBom =
      bytes.length >= 3 &&
      bytes[0] == 0xEF &&
      bytes[1] == 0xBB &&
      bytes[2] == 0xBF;
  final body = hasBom ? bytes.sublist(3) : bytes;
  try {
    return utf8.decode(body);
  } on FormatException {
    return latin1.decode(body);
  }
}

int? _millis(RegExpMatch m) {
  final hours = int.tryParse(m.group(1) ?? '0');
  final minutes = int.tryParse(m.group(2)!);
  final seconds = int.tryParse(m.group(3)!);
  if (hours == null || minutes == null || seconds == null || seconds > 59) {
    return null;
  }
  final fraction = m.group(4);
  // `.5` is 500 ms, `.05` is 50 ms, `.005` is 5 ms.
  final ms = fraction == null
      ? 0
      : int.parse(fraction.padRight(3, '0').substring(0, 3));
  return ((hours * 60 + minutes) * 60 + seconds) * 1000 + ms;
}
