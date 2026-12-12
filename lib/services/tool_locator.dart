import 'dart:io';

import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tool_locator.g.dart';

/// Command-line tools Lume bundles for subtitle sync (docs/09 — Bundled
/// tools, ADR 0003).
enum BundledTool {
  /// Subtitle aligner (GPL-3.0, separate process).
  alass('alass-cli', ['alass-cli', 'alass']),

  /// Used by alass and SyncService to read audio and embedded subtitles.
  ffmpeg('ffmpeg', ['ffmpeg']),

  /// Used by alass and SyncService to list streams.
  ffprobe('ffprobe', ['ffprobe']);

  const BundledTool(this.bundledName, this.pathNames);

  /// File name in the build's `tools/` folder, without `.exe`.
  final String bundledName;

  /// Names tried on `PATH`, in order (alass packages often install it as
  /// `alass`).
  final List<String> pathNames;
}

/// Where a tool was found.
enum ToolSource {
  /// `<executable dir>/tools/`, placed there by `tools/fetch_tools.dart`.
  bundled,

  /// A folder on `PATH` (dev fallback).
  path,
}

/// A tool [ToolLocator] found.
@immutable
class ToolLocation {
  const ToolLocation(this.path, this.source);

  final String path;
  final ToolSource source;

  @override
  bool operator ==(Object other) =>
      other is ToolLocation && other.path == path && other.source == source;

  @override
  int get hashCode => Object.hash(path, source);

  @override
  String toString() => 'ToolLocation($path, ${source.name})';
}

/// Tells whether [path] is a file the process can run.
typedef ExecutableCheck = bool Function(String path);

/// Finds the bundled tools: the build's `tools/` folder next to the app's
/// executable first, then `PATH` (dev fallback, docs/09).
class ToolLocator {
  ToolLocator({
    required this._executablePath,
    required this._environment,
    bool? isWindows,
    ExecutableCheck? isExecutable,
  }) : _isWindows = isWindows ?? Platform.isWindows,
       _isExecutable = isExecutable ?? _defaultIsExecutable;

  /// Locator for the running app.
  factory ToolLocator.forCurrentProcess() => ToolLocator(
    executablePath: Platform.resolvedExecutable,
    environment: Platform.environment,
  );

  final String _executablePath;
  final Map<String, String> _environment;
  final bool _isWindows;
  final ExecutableCheck _isExecutable;

  p.Context get _path => _isWindows ? p.windows : p.posix;

  /// The build's tools folder: `<executable dir>/tools`.
  String get bundledDir => _path.join(_path.dirname(_executablePath), 'tools');

  /// Where [tool] is, or null when it is in neither place.
  ToolLocation? locate(BundledTool tool) {
    final bundled = _path.join(bundledDir, _fileName(tool.bundledName));
    if (_isExecutable(bundled)) {
      return ToolLocation(bundled, ToolSource.bundled);
    }
    for (final dir in _pathDirs()) {
      for (final name in tool.pathNames) {
        final candidate = _path.join(dir, _fileName(name));
        if (_isExecutable(candidate)) {
          return ToolLocation(candidate, ToolSource.path);
        }
      }
    }
    return null;
  }

  /// Every tool, with null for the ones not found.
  Map<BundledTool, ToolLocation?> locateAll() => {
    for (final tool in BundledTool.values) tool: locate(tool),
  };

  /// Environment for running alass: points it at the ffmpeg and ffprobe
  /// found here (docs/05 — `ALASS_FFMPEG_PATH`, `ALASS_FFPROBE_PATH`).
  /// Leaves out a tool that isn't found.
  Map<String, String> alassEnvironment() {
    final ffmpeg = locate(BundledTool.ffmpeg);
    final ffprobe = locate(BundledTool.ffprobe);
    return {
      if (ffmpeg != null) 'ALASS_FFMPEG_PATH': ffmpeg.path,
      if (ffprobe != null) 'ALASS_FFPROBE_PATH': ffprobe.path,
    };
  }

  String _fileName(String name) => _isWindows ? '$name.exe' : name;

  Iterable<String> _pathDirs() {
    // Windows keeps the name as "Path"; look it up without case there.
    String? raw;
    if (_isWindows) {
      for (final entry in _environment.entries) {
        if (entry.key.toUpperCase() == 'PATH') {
          raw = entry.value;
          break;
        }
      }
    } else {
      raw = _environment['PATH'];
    }
    if (raw == null) return const [];
    return raw
        .split(_isWindows ? ';' : ':')
        .map((dir) => dir.trim())
        .where((dir) => dir.isNotEmpty);
  }

  static bool _defaultIsExecutable(String path) {
    final stat = FileStat.statSync(path);
    if (stat.type != FileSystemEntityType.file) return false;
    if (Platform.isWindows) return true;
    // Any of the owner, group or other execute bits.
    return stat.mode & 0x49 != 0;
  }
}

/// Tool locator for the running app.
@Riverpod(keepAlive: true)
ToolLocator toolLocator(Ref ref) => ToolLocator.forCurrentProcess();
