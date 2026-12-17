import 'dart:io';

import 'package:lume/core/errors.dart';
import 'package:lume/core/filename_parser.dart';
import 'package:lume/core/result.dart';
import 'package:lume/features/home/data/file_manager.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/video_thumbnails.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'recent_controller.g.dart';

/// One card under Recent on Home (docs/07).
class RecentVideo {
  /// Creates a recent video.
  const RecentVideo({
    required this.mediaKey,
    required this.path,
    required this.title,
    required this.position,
    required this.duration,
    required this.completed,
    this.thumbnail,
    this.missing = false,
    this.lastPlayed,
    this.size = 0,
    this.continueHidden = false,
  });

  /// The media key (docs/03).
  final String mediaKey;

  /// Where the file was last opened from.
  final String path;

  /// File name without the extension.
  final String title;

  /// The saved position.
  final Duration position;

  /// The duration, zero until the file has played.
  final Duration duration;

  /// Whether it was watched to 95%.
  final bool completed;

  /// The thumbnail taken once playback ran steadily past 10% (V-02).
  final File? thumbnail;

  /// When it was last played (V-03), shown as "Today, 00:12".
  final DateTime? lastPlayed;

  /// Whether the file is no longer where it was opened from (moved or
  /// deleted, P8-06). Streams and URLs are never missing.
  final bool missing;

  /// The file's size in bytes when it was last opened.
  final int size;

  /// Whether it was taken off Continue watching by hand (V-05).
  final bool continueHidden;

  /// What the file name says: the clean title, year, season and episode
  /// (V-01), so cards never show release tags like "1080p.BluRay.x265".
  ParsedName get name => parseFileName(title);

  /// The title to show: the file name without its release tags.
  String get displayTitle => name.title;

  /// Watched share 0.0–1.0 for the progress bar.
  double get progress {
    if (completed) return 1;
    if (duration <= Duration.zero) return 0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  /// Where it would resume, or null when it would start at the beginning.
  Duration? get resumeAt => resumePoint(position, duration);
}

/// Whether [path] is a local file that no longer exists. A URL such as
/// `https://` is never missing: Lume can't tell without opening it.
bool isMissingFile(String path) {
  final scheme = RegExp('^([a-zA-Z][a-zA-Z0-9+.-]+)://').firstMatch(path);
  if (scheme != null && scheme.group(1)!.toLowerCase() != 'file') return false;
  final local = scheme != null ? Uri.parse(path).toFilePath() : path;
  try {
    return !File(local).existsSync();
  } on Object {
    return false;
  }
}

/// Shows the system file manager; tests override it.
@Riverpod(keepAlive: true)
FileManager fileManager(Ref ref) => const SystemFileManager();

/// Home's Recent list, newest first, kept up to date.
@riverpod
class RecentController extends _$RecentController {
  @override
  Stream<List<RecentVideo>> build() async* {
    final service = ref.watch(mediaHistoryServiceProvider);
    Directory? thumbnails;
    try {
      thumbnails = await ref.watch(thumbnailsDirProvider.future);
    } on Object {
      thumbnails = null;
    }
    yield* service.watchRecent().map(
      (rows) => [
        for (final row in rows)
          RecentVideo(
            mediaKey: row.mediaKey,
            path: row.path,
            title: row.title ?? p.basenameWithoutExtension(row.path),
            position: Duration(milliseconds: row.lastPositionMs),
            duration: Duration(milliseconds: row.durationMs ?? 0),
            completed: row.completed,
            thumbnail: _thumbnail(thumbnails, row.mediaKey),
            missing: isMissingFile(row.path),
            lastPlayed: row.lastPlayedAt,
            size: row.size,
            continueHidden: row.continueHidden,
          ),
      ],
    );
  }

  File? _thumbnail(Directory? dir, String mediaKey) =>
      dir == null ? null : existingThumbnail(dir, mediaKey);

  /// Marks [mediaKey] watched or not watched (V-05). A library video
  /// that was never played is added from its [path] (V-07).
  Future<Result<void, LumeError>> markWatched(
    String mediaKey, {
    required bool watched,
    String? path,
    int size = 0,
  }) => ref
      .read(mediaHistoryServiceProvider)
      .markWatched(mediaKey, watched: watched, path: path, size: size);

  /// Takes [mediaKey] off Continue watching; History keeps it (V-05).
  Future<Result<void, LumeError>> hideFromContinue(String mediaKey) =>
      ref.read(mediaHistoryServiceProvider).hideFromContinue(mediaKey);

  /// Takes [mediaKey] off Recent (right-click → Remove from history).
  Future<Result<void, LumeError>> remove(String mediaKey) =>
      ref.read(mediaHistoryServiceProvider).removeFromRecent(mediaKey);

  /// Shows [path] in its folder (right-click → Show in folder).
  Future<bool> showInFolder(String path) =>
      ref.read(fileManagerProvider).reveal(path);
}
