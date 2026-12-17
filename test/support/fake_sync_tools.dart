import 'dart:convert';
import 'dart:io';

import 'package:lume/services/tool_locator.dart';
import 'package:path/path.dart' as p;

/// Stand-ins for alass-cli, ffmpeg and ffprobe: small Python scripts in a
/// temp folder, found by a [ToolLocator] as bundled tools.
///
/// alass shifts every SRT/VTT time by `shiftMs` (default −2 s) into its
/// output file. Write `fail`, `hang` or `nooutput` with [setMode] to make
/// it exit 1, sleep or write nothing. ffmpeg writes a two-cue SRT (first
/// cue at 3 s) to its last argument; asked for sound on `pipe:1`, it
/// writes 8 kHz 16-bit mono with loud stretches where [speechAt] says
/// (hum elsewhere), and in `hang` mode sleeps. ffprobe prints what
/// [probe] set, as JSON. Every call is logged to [calls].
class FakeSyncTools {
  FakeSyncTools._(this.dir);

  static Future<FakeSyncTools> create({int shiftMs = -2000}) async {
    final dir = Directory.systemTemp.createTempSync('lume_sync_tools_');
    final tools = FakeSyncTools._(dir);
    final bin = Directory(p.join(dir.path, 'app', 'tools'))
      ..createSync(recursive: true);
    for (final (name, body) in [
      ('alass-cli', _alass),
      ('ffmpeg', _ffmpeg),
      ('ffprobe', _ffprobe),
    ]) {
      final file = File(p.join(bin.path, name))
        ..writeAsStringSync(
          body.replaceAll('@DIR@', dir.path).replaceAll('@SHIFT@', '$shiftMs'),
        );
      await Process.run('chmod', ['+x', file.path]);
    }
    tools.setMode('ok');
    return tools;
  }

  final Directory dir;

  /// A locator that finds the stand-ins next to a fake executable.
  ToolLocator get locator => ToolLocator(
    executablePath: p.join(dir.path, 'app', 'lume'),
    environment: const {'PATH': ''},
    isWindows: false,
  );

  /// A locator whose tools folder lacks [missing].
  ToolLocator locatorWithout(String missing) {
    File(p.join(dir.path, 'app', 'tools', missing)).deleteSync();
    return locator;
  }

  void setMode(String mode) =>
      File(p.join(dir.path, 'mode')).writeAsStringSync(mode);

  /// Where the stand-in ffmpeg's sound has speech, and how long it runs.
  /// With [centre] false the centre channel is quiet and the speech is
  /// only in the front channels, as in a film whose dialogue is elsewhere.
  void speechAt(
    List<(double, double)> spans, {
    required double length,
    bool centre = true,
  }) => File(p.join(dir.path, 'speech.json')).writeAsStringSync(
    jsonEncode({
      'length': length,
      'centre': centre,
      'spans': [
        for (final (a, b) in spans) [a, b],
      ],
    }),
  );

  /// What the stand-in ffmpeg takes out of the video as its subtitles
  /// (two short lines when never set).
  void embeddedSubtitles(String srt) =>
      File(p.join(dir.path, 'embedded.srt')).writeAsStringSync(srt);

  /// What the stand-in ffprobe reports: the audio's channels and start,
  /// and the file's start and length, in seconds.
  void probe({
    int channels = 2,
    double audioStart = 0,
    double fileStart = 0,
    double? duration,
  }) => File(p.join(dir.path, 'probe.json')).writeAsStringSync(
    jsonEncode({
      'streams': [
        {'channels': channels, 'start_time': '$audioStart'},
      ],
      'format': {
        'start_time': '$fileStart',
        if (duration != null) 'duration': '$duration',
      },
    }),
  );

  /// Each tool call: `tool`, `args`, and for alass the ALASS_* variables.
  List<Map<String, dynamic>> get calls {
    final log = File(p.join(dir.path, 'log.jsonl'));
    if (!log.existsSync()) return const [];
    return [
      for (final line in log.readAsLinesSync())
        if (line.isNotEmpty) jsonDecode(line) as Map<String, dynamic>,
    ];
  }

  void dispose() => dir.deleteSync(recursive: true);
}

const _alass = r'''
#!/usr/bin/env python3
import json, os, re, sys, time
d = "@DIR@"
args = sys.argv[1:]
with open(os.path.join(d, "log.jsonl"), "a") as f:
    f.write(json.dumps({"tool": "alass", "args": args,
        "ffmpeg": os.environ.get("ALASS_FFMPEG_PATH"),
        "ffprobe": os.environ.get("ALASS_FFPROBE_PATH")}) + "\n")
mode = open(os.path.join(d, "mode")).read().strip()
if mode == "fail":
    sys.stderr.write("reading video\nerror: no audio stream found\n")
    sys.exit(1)
if mode == "hang":
    time.sleep(60)
if mode == "nooutput":
    sys.exit(0)
shift = @SHIFT@
def move(m):
    t = ((int(m[1]) * 60 + int(m[2])) * 60 + int(m[3])) * 1000 + int(m[4]) + shift
    t = max(t, 0)
    return "%02d:%02d:%02d,%03d" % (t // 3600000, t // 60000 % 60, t // 1000 % 60, t % 1000)
text = open(args[1], encoding="utf-8").read()
text = re.sub(r"(\d+):(\d\d):(\d\d)[,.](\d{3})", move, text)
open(args[2], "w", encoding="utf-8").write(text)
''';

const _ffmpeg = r'''
#!/usr/bin/env python3
import array, json, math, os, random, sys, time
d = "@DIR@"
with open(os.path.join(d, "log.jsonl"), "a") as f:
    f.write(json.dumps({"tool": "ffmpeg", "args": sys.argv[1:]}) + "\n")
if sys.argv[-1] == "pipe:1":
    if open(os.path.join(d, "mode")).read().strip() == "hang":
        time.sleep(60)
    spec = json.load(open(os.path.join(d, "speech.json")))
    rate = 8000
    n = int(spec["length"] * rate)
    rnd = random.Random(7)
    out = array.array("h", (rnd.randint(-60, 60) for _ in range(n)))
    for a, b in spec["spans"]:
        for i in range(max(0, int(a * rate)), min(n, int(b * rate))):
            out[i] = int(9000 * math.sin(i * 0.9)) + rnd.randint(-60, 60)
    af = sys.argv[sys.argv.index("-af") + 1] if "-af" in sys.argv else ""
    if "pan=mono|c0=FC," in af and not spec.get("centre", True):
        out = array.array("h", (rnd.randint(-60, 60) for _ in range(n)))
    sys.stdout.buffer.write(out.tobytes())
    sys.exit(0)
embedded = os.path.join(d, "embedded.srt")
if os.path.exists(embedded):
    open(sys.argv[-1], "w").write(open(embedded).read())
    sys.exit(0)
open(sys.argv[-1], "w").write(
    "1\n00:00:03,000 --> 00:00:05,000\nHello\n\n"
    "2\n00:00:08,000 --> 00:00:09,500\nAgain\n")
''';

const _ffprobe = '''
#!/bin/sh
cat "@DIR@/probe.json" 2>/dev/null
exit 0
''';
