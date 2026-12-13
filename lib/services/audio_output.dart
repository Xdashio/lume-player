import 'dart:convert';
import 'dart:io';

import 'package:lume/services/audio_output_windows.dart';
import 'package:lume/services/player_engine.dart';
import 'package:meta/meta.dart';

/// A place the sound plays: speakers, headphones, a Bluetooth headset.
///
/// [id] is stable across runs (the system's own name for the device) and
/// keys the delay saved for it; [label] is what the user sees.
@immutable
class AudioOutput {
  const AudioOutput(this.id, this.label);

  /// Used when Lume can't ask the system which device is the default.
  static const systemDefault = AudioOutput('auto', 'System default');

  final String id;
  final String label;

  @override
  bool operator ==(Object other) =>
      other is AudioOutput && other.id == id && other.label == label;

  @override
  int get hashCode => Object.hash(id, label);

  @override
  String toString() => 'AudioOutput($id, $label)';
}

/// Finds where the sound plays now.
// ignore: one_member_abstracts
abstract interface class AudioOutputProbe {
  Future<AudioOutput> current();
}

/// Runs a command and returns its stdout, or null when it fails.
typedef CommandRunner = Future<String?> Function(
  String executable,
  List<String> arguments,
);

Future<String?> _run(String executable, List<String> arguments) async {
  try {
    final result = await Process.run(
      executable,
      arguments,
      environment: const {'LC_ALL': 'C'},
    );
    return result.exitCode == 0 ? result.stdout as String : null;
  } on Object {
    return null;
  }
}

/// mpv's `audio-device` when the user set one, otherwise the system's
/// default output: PulseAudio/PipeWire on Linux (`pactl`, then `wpctl`),
/// the default render endpoint on Windows. Other systems report
/// [AudioOutput.systemDefault].
class SystemAudioOutputProbe implements AudioOutputProbe {
  SystemAudioOutputProbe(
    this._engine, {
    CommandRunner? run,
    String? os,
    AudioOutput? Function()? windowsDefault,
  }) : _runCommand = run ?? _run,
       _os = os ?? Platform.operatingSystem,
       _windowsDefault = windowsDefault ?? windowsDefaultOutput;

  final PlayerEngine _engine;
  final CommandRunner _runCommand;
  final String _os;
  final AudioOutput? Function() _windowsDefault;

  @override
  Future<AudioOutput> current() async {
    final device = (await _engine.getProperty('audio-device')).trim();
    if (device.isNotEmpty && device != 'auto') {
      final names = parseMpvDeviceList(
        await _engine.getProperty('audio-device-list'),
      );
      return AudioOutput(stripAoPrefix(device), names[device] ?? device);
    }
    final found = switch (_os) {
      'linux' => await _linuxDefault(),
      'windows' => _tryWindows(),
      _ => null,
    };
    return found ?? AudioOutput.systemDefault;
  }

  AudioOutput? _tryWindows() {
    try {
      return _windowsDefault();
    } on Object {
      return null;
    }
  }

  Future<AudioOutput?> _linuxDefault() async {
    final sink = (await _runCommand('pactl', ['get-default-sink']))?.trim();
    if (sink != null && sink.isNotEmpty) {
      final list = await _runCommand('pactl', ['list', 'sinks']);
      final label = list == null ? null : pactlSinkDescription(list, sink);
      return AudioOutput(sink, label ?? sink);
    }
    final inspect = await _runCommand('wpctl', [
      'inspect',
      '@DEFAULT_AUDIO_SINK@',
    ]);
    return inspect == null ? null : parseWpctlInspect(inspect);
  }
}

/// `pulse/rec` → `rec`, `wasapi/{…}` → `{…}`: the system's own id, so a
/// device picked in mpv and the same device as default share one delay.
String stripAoPrefix(String device) {
  final slash = device.indexOf('/');
  return slash < 0 ? device : device.substring(slash + 1);
}

/// mpv's `audio-device-list` (JSON) as name → description.
Map<String, String> parseMpvDeviceList(String raw) {
  try {
    final list = jsonDecode(raw);
    if (list is! List) return const {};
    return {
      for (final entry in list.whereType<Map<String, dynamic>>())
        if (entry['name'] is String)
          entry['name'] as String:
              (entry['description'] as String?) ?? entry['name'] as String,
    };
  } on FormatException {
    return const {};
  }
}

/// The `Description:` of sink [name] in `pactl list sinks` (run with
/// LC_ALL=C so the field names are English).
String? pactlSinkDescription(String output, String name) {
  String? current;
  for (final line in const LineSplitter().convert(output)) {
    final trimmed = line.trim();
    if (trimmed.startsWith('Name:')) {
      current = trimmed.substring('Name:'.length).trim();
    } else if (trimmed.startsWith('Description:') && current == name) {
      return trimmed.substring('Description:'.length).trim();
    }
  }
  return null;
}

/// `node.name` and `node.description` from `wpctl inspect`.
AudioOutput? parseWpctlInspect(String output) {
  String? field(String key) {
    final match = RegExp('${RegExp.escape(key)}\\s*=\\s*"([^"]*)"')
        .firstMatch(output);
    return match?.group(1);
  }

  final name = field('node.name');
  if (name == null || name.isEmpty) return null;
  return AudioOutput(name, field('node.description') ?? name);
}
