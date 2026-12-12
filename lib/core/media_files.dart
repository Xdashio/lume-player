import 'package:path/path.dart' as p;

/// Video file extensions Lume opens (docs/09 — File associations).
const videoExtensions = [
  'mkv',
  'mp4',
  'm4v',
  'avi',
  'mov',
  'webm',
  'wmv',
  'flv',
  'ts',
  'm2ts',
  'mpg',
];

/// Subtitle file extensions, opened only on top of a video (docs/09).
const subtitleExtensions = ['srt', 'ass', 'ssa', 'vtt', 'sub'];

/// What a file is, judged by its extension.
enum MediaKind {
  /// One of [videoExtensions].
  video,

  /// One of [subtitleExtensions].
  subtitle,

  /// Anything else.
  other,
}

/// Returns the [MediaKind] of [path] from its extension, ignoring case.
MediaKind mediaKindOf(String path) {
  final ext = p.extension(path).toLowerCase().replaceFirst('.', '');
  if (videoExtensions.contains(ext)) return MediaKind.video;
  if (subtitleExtensions.contains(ext)) return MediaKind.subtitle;
  return MediaKind.other;
}

/// [path] in the native form of the OS: on Windows, `C:/a/b.mkv` becomes
/// `C:\a\b.mkv`. media_kit reports Windows paths with forward slashes,
/// which Explorer and the history table must not see. URLs are kept as-is.
String localPath(String path, {p.Context? context}) {
  if (path.contains('://')) return path;
  return (context ?? p.context).normalize(path);
}
