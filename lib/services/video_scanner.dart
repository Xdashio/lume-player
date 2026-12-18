import 'dart:io';
import 'dart:isolate';

import 'package:lume/core/filename_parser.dart';
import 'package:lume/core/media_files.dart';
import 'package:lume/data/db/daos/video_dao.dart';
import 'package:lume/services/file_hash.dart';
import 'package:path/path.dart' as p;

/// A folder to scan, by its id in `video_folders`.
typedef VideoRoot = ({int id, String path});

/// A video file the scan found new or changed (V-06).
typedef FoundVideo = ({
  String path,
  int folderId,
  int size,
  int mtime,
  String mediaKey,
});

/// What one scan of the video folders found.
typedef VideoScan = ({
  /// New or changed files.
  List<FoundVideo> found,

  /// Every video file seen, changed or not.
  int files,

  /// Known files that are gone from folders that are still there.
  List<String> vanished,

  /// Folders that weren't there: their videos are kept.
  List<int> missingRoots,
});

/// Scans [roots] in an isolate; see [scanVideoFoldersSync].
Future<VideoScan> scanVideoFolders(
  List<VideoRoot> roots,
  Map<String, KnownVideo> known,
) => Isolate.run(() => scanVideoFoldersSync(roots, known));

/// Lists every video file under [roots], skipping hidden folders and
/// files. A file whose size and mtime match [known] is left alone; the
/// rest are hashed for their media key, so progress already saved for a
/// played file joins up with it.
VideoScan scanVideoFoldersSync(
  List<VideoRoot> roots,
  Map<String, KnownVideo> known,
) {
  final found = <FoundVideo>[];
  final seen = <String>{};
  final missing = <int>[];
  final scannedRoots = <String>[];
  for (final root in roots) {
    final dir = Directory(root.path);
    if (!dir.existsSync()) {
      missing.add(root.id);
      continue;
    }
    scannedRoots.add(root.path);
    for (final file in _videoFiles(dir)) {
      final FileStat stat;
      try {
        stat = file.statSync();
      } on FileSystemException {
        continue;
      }
      final path = file.path;
      if (!seen.add(path)) continue;
      final mtime = stat.modified.millisecondsSinceEpoch;
      final before = known[path];
      if (before != null && before.mtime == mtime && before.size == stat.size) {
        continue;
      }
      try {
        found.add((
          path: path,
          folderId: root.id,
          size: stat.size,
          mtime: mtime,
          mediaKey: mediaKeySync(path),
        ));
      } on FileSystemException {
        continue;
      }
    }
  }
  final vanished = [
    for (final path in known.keys)
      if (!seen.contains(path) && scannedRoots.any((r) => p.isWithin(r, path)))
        path,
  ];
  return (
    found: found,
    files: seen.length,
    vanished: vanished,
    missingRoots: missing,
  );
}

Iterable<File> _videoFiles(Directory dir) sync* {
  final List<FileSystemEntity> entries;
  try {
    entries = dir.listSync(followLinks: false);
  } on FileSystemException {
    return;
  }
  for (final entry in entries) {
    final name = p.basename(entry.path);
    if (name.startsWith('.')) continue;
    if (entry is Directory) {
      yield* _videoFiles(entry);
    } else if (entry is File && isVideoPath(entry.path)) {
      yield entry;
    }
  }
}

/// Whether [path] has one of the video extensions Lume opens.
bool isVideoPath(String path) {
  final ext = p.extension(path).toLowerCase();
  return ext.length > 1 && videoExtensions.contains(ext.substring(1));
}

/// What kind of video a file is, and its clean title, from its name.
///
/// A season and episode make it an `episode` of the show the name or
/// its folders give; a year makes it a `movie`; anything else is
/// `other`, like a phone clip or a lecture.
typedef VideoKind = ({
  String kind,
  String title,
  int? year,
  int? season,
  int? episode,
});

/// Sorts the file at [path] into a [VideoKind].
VideoKind classifyVideo(String path) {
  final name = parseFileName(p.basenameWithoutExtension(path));
  if (name.episode != null) {
    final show = _hasWords(name.title) ? name.title : _showFromFolders(path);
    return (
      kind: 'episode',
      title: show,
      year: name.year,
      season: name.season ?? _seasonFromFolders(path) ?? 1,
      episode: name.episode,
    );
  }
  return (
    kind: name.year != null ? 'movie' : 'other',
    title: name.title,
    year: name.year,
    season: null,
    episode: null,
  );
}

final _seasonFolder = RegExp(
  r'^(?:season|series|s)[ ._-]?(\d{1,2})$',
  caseSensitive: false,
);

// A name that is only an episode marker, like "2x04", "S02E01" or "05".
final _onlyMarker = RegExp(
  r'^(?:s?\d{1,2}[ ._-]?[ex]\d{1,3}|e?\d{1,3})$',
  caseSensitive: false,
);

bool _hasWords(String title) =>
    RegExp('[A-Za-z]').hasMatch(title) && !_onlyMarker.hasMatch(title.trim());

/// "Harbor Lights/Season 1/E03.mkv" is Harbor Lights.
String _showFromFolders(String path) {
  final parts = p.split(p.dirname(path)).reversed;
  for (final part in parts) {
    if (_seasonFolder.hasMatch(part)) continue;
    final title = parseFileName(part).title;
    if (_hasWords(title)) return title;
  }
  return p.basenameWithoutExtension(path);
}

int? _seasonFromFolders(String path) {
  final match = _seasonFolder.firstMatch(p.basename(p.dirname(path)));
  return match == null ? null : int.parse(match.group(1)!);
}
