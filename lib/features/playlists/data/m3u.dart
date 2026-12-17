import 'dart:convert';

import 'package:path/path.dart' as p;

/// Reading and writing `.m3u` playlists (P6-04, docs/07 · Playlists).
///
/// Everything here is pure; the service does the file IO. An entry is
/// resolved against the folder the .m3u sits in, so a playlist that
/// travels with its music keeps working; entries written on Windows
/// (`C:\music\a.mp3`, `sub\a.mp3`) read correctly on Linux too.

/// The file locations an .m3u lists: every line that isn't blank or a
/// comment (`#EXTM3U`, `#EXTINF:180,Song`, `#EXTALB:…`), trimmed.
List<String> parseM3u(String contents) => [
  for (final line in contents.split(RegExp(r'\r\n|\r|\n')))
    if (line.trim().isNotEmpty && !line.trim().startsWith('#')) line.trim(),
];

/// The text of an .m3u file's [bytes]. `.m3u8` files are UTF-8, but
/// plain `.m3u` files are often in the system's legacy code page, so:
/// UTF-16 with a byte order mark, then UTF-8 (BOM or not), and Latin-1
/// when the bytes aren't valid UTF-8.
String decodeM3u(List<int> bytes) {
  if (bytes.length >= 2) {
    final le = bytes[0] == 0xFF && bytes[1] == 0xFE;
    final be = bytes[0] == 0xFE && bytes[1] == 0xFF;
    if (le || be) {
      final units = <int>[
        for (var i = 2; i + 1 < bytes.length; i += 2)
          if (le)
            bytes[i] | bytes[i + 1] << 8
          else
            bytes[i] << 8 | bytes[i + 1],
      ];
      return String.fromCharCodes(units);
    }
  }
  final body =
      bytes.length >= 3 &&
          bytes[0] == 0xEF &&
          bytes[1] == 0xBB &&
          bytes[2] == 0xBF
      ? bytes.sublist(3)
      : bytes;
  try {
    return utf8.decode(body);
  } on FormatException {
    return latin1.decode(body);
  }
}

/// Where the entry [entry] of an .m3u saved in [baseDir] points.
///
/// A path that is absolute is kept as written: a Windows drive or UNC
/// path stays Windows-style, a POSIX path stays POSIX. A `file://` URI
/// becomes the path it names, in the style it is written for. A relative
/// entry is joined to [baseDir] in [baseDir]'s own style, so `sub\a.mp3`
/// from a Windows file resolves on Linux and `sub/a.mp3` the other way
/// round.
String resolveM3uEntry(String entry, {required String baseDir}) {
  final trimmed = entry.trim();
  final fromUri = _fileUriPath(trimmed);
  if (fromUri != null) return fromUri;
  if (p.posix.isAbsolute(trimmed)) return p.posix.normalize(trimmed);
  if (isWindowsPath(trimmed)) return p.windows.normalize(trimmed);
  final style = styleOf(baseDir);
  return style.normalize(
    style.joinAll([baseDir, ...trimmed.split(RegExp(r'[\\/]+'))]),
  );
}

/// One song as an .m3u file lists it.
class M3uEntry {
  const M3uEntry({
    required this.title,
    required this.durationMs,
    required this.path,
  });

  /// The song's title, shown by players that read `#EXTINF`.
  final String title;
  final int durationMs;

  /// Where the file is, absolute; [writeM3u] makes it relative.
  final String path;
}

/// The text of an .m3u file listing [entries], their paths written
/// relative to [baseDir] (the folder the file will be saved in), so the
/// file can be moved or shared with the music it points at.
String writeM3u(List<M3uEntry> entries, {required String baseDir}) {
  final style = styleOf(baseDir);
  final out = StringBuffer('#EXTM3U\n');
  for (final entry in entries) {
    final title = entry.title.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    final seconds = (entry.durationMs / 1000).round();
    out
      ..writeln('#EXTINF:$seconds,$title')
      ..writeln(_relativeTo(style, entry.path, baseDir));
  }
  return out.toString();
}

/// The path a `file:` URI entry names, or null when [entry] isn't one
/// (or can't be read as one). `file:///C:/a%20b.mp3` and
/// `file://server/share/a.mp3` are Windows paths; `file:///home/a.mp3`
/// is POSIX.
String? _fileUriPath(String entry) {
  if (!entry.toLowerCase().startsWith('file:')) return null;
  try {
    final uri = Uri.parse(entry);
    final windows =
        uri.host.isNotEmpty ||
        RegExp(r'^/?[A-Za-z]:([/\\]|$)').hasMatch(uri.path);
    final path = uri.toFilePath(windows: windows);
    return windows ? p.windows.normalize(path) : p.posix.normalize(path);
  } on Object {
    return null;
  }
}

/// The path style [path] is written in: Windows for a drive or UNC
/// path, POSIX otherwise.
p.Context styleOf(String path) => isWindowsPath(path) ? p.windows : p.posix;

/// Whether [path] is written the Windows way: `C:\a`, `C:/a` or
/// `\\server\a`.
bool isWindowsPath(String path) =>
    path.startsWith(r'\\') || RegExp(r'^[A-Za-z]:[\\/]').hasMatch(path);

String _relativeTo(p.Context style, String path, String baseDir) {
  try {
    return style.relative(path, from: baseDir);
  } on Object {
    // Another drive, or a path this style can't relate to [baseDir].
    return path;
  }
}
