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
/// cue at 3 s) to its last argument. Every call is logged to [calls].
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
import json, os, sys
d = "@DIR@"
with open(os.path.join(d, "log.jsonl"), "a") as f:
    f.write(json.dumps({"tool": "ffmpeg", "args": sys.argv[1:]}) + "\n")
open(sys.argv[-1], "w").write(
    "1\n00:00:03,000 --> 00:00:05,000\nHello\n\n"
    "2\n00:00:08,000 --> 00:00:09,500\nAgain\n")
''';

const _ffprobe = '''
#!/bin/sh
exit 0
''';
