import 'dart:io';

import 'package:lume/data/db/daos/video_dao.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:lume/services/video_thumbnails.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod/riverpod.dart';

/// Where a library video stands for the person watching (V-07).
enum WatchState {
  /// Never started, or marked not watched.
  notWatched,

  /// Started and not finished.
  inProgress,

  /// Watched to the end, or marked watched.
  watched,
}

/// The filters over a library grid (V-07).
enum LibraryFilter { all, notWatched, inProgress, watched }

/// The orders of a library grid (V-07).
enum LibrarySort { recentlyWatched, title, year, recentlyAdded }

/// One video from the video folders, with what Lume knows of its
/// watching (V-07).
class LibraryVideo {
  /// Creates the library video for [item]; [video] carries its history
  /// in the shape the Recent cards and the video menu use.
  const LibraryVideo({required this.item, required this.video});

  /// The scanned file.
  final VideoItem item;

  /// The same video as Recent sees it, so it plays, resumes and opens
  /// the same menu.
  final RecentVideo video;

  /// The clean title: a film's name, or an episode's show.
  String get title => item.title;

  /// The year from the file name, if it has one.
  int? get year => item.year;

  /// When the scan first found it.
  DateTime get addedAt => item.addedAt;

  /// Whether it was watched, started or not yet.
  WatchState get state {
    if (video.completed) return WatchState.watched;
    if (video.position > Duration.zero) return WatchState.inProgress;
    return WatchState.notWatched;
  }
}

/// [row] as a [LibraryVideo], with its saved frame from [thumbnails].
LibraryVideo libraryVideo(VideoWithHistory row, {Directory? thumbnails}) {
  final item = row.item;
  final history = row.history;
  return LibraryVideo(
    item: item,
    video: RecentVideo(
      mediaKey: item.mediaKey,
      path: item.path,
      title: p.basenameWithoutExtension(item.path),
      position: Duration(milliseconds: history?.lastPositionMs ?? 0),
      duration: Duration(milliseconds: history?.durationMs ?? 0),
      completed: history?.completed ?? false,
      thumbnail: thumbnails == null
          ? null
          : existingThumbnail(thumbnails, item.mediaKey),
      missing: isMissingFile(item.path),
      lastPlayed: history?.lastPlayedAt,
      size: item.size,
      continueHidden: history?.continueHidden ?? false,
    ),
  );
}

/// The videos in [videos] that [filter] keeps.
List<LibraryVideo> filterLibrary(
  Iterable<LibraryVideo> videos,
  LibraryFilter filter,
) => [
  for (final v in videos)
    if (switch (filter) {
      LibraryFilter.all => true,
      LibraryFilter.notWatched => v.state == WatchState.notWatched,
      LibraryFilter.inProgress => v.state == WatchState.inProgress,
      LibraryFilter.watched => v.state == WatchState.watched,
    })
      v,
];

/// [videos] in the order [sort] asks for. Ties, and videos with no
/// date or year, fall back to the title.
List<LibraryVideo> sortLibrary(
  Iterable<LibraryVideo> videos,
  LibrarySort sort,
) {
  int byTitle(LibraryVideo a, LibraryVideo b) {
    final t = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return t != 0 ? t : a.item.path.compareTo(b.item.path);
  }

  // Newest first, with the unknown last.
  int newest<T extends Comparable<Object>>(T? a, T? b) => switch ((a, b)) {
    (null, null) => 0,
    (null, _) => 1,
    (_, null) => -1,
    (final a?, final b?) => b.compareTo(a),
  };

  int compare(LibraryVideo a, LibraryVideo b) {
    final first = switch (sort) {
      LibrarySort.title => 0,
      LibrarySort.recentlyWatched => newest(
        a.video.lastPlayed,
        b.video.lastPlayed,
      ),
      LibrarySort.year => newest(a.year, b.year),
      LibrarySort.recentlyAdded => newest(a.addedAt, b.addedAt),
    };
    return first != 0 ? first : byTitle(a, b);
  }

  return [...videos]..sort(compare);
}

/// The deepest folder that holds every one of [paths], or null when
/// there are none or they share no folder.
String? commonFolder(Iterable<String> paths) {
  List<String>? shared;
  for (final path in paths) {
    final parts = p.split(p.dirname(path));
    if (shared == null) {
      shared = parts;
      continue;
    }
    var n = 0;
    while (n < shared.length && n < parts.length && shared[n] == parts[n]) {
      n++;
    }
    shared = shared.sublist(0, n);
  }
  if (shared == null || shared.isEmpty) return null;
  return p.joinAll(shared);
}

/// [path] with the home folder written as `~`, as people say it.
String shortFolder(String path, {String? home}) {
  final h = home ?? Platform.environment['HOME'];
  if (h == null || h.isEmpty || Platform.isWindows) return path;
  if (path == h) return '~';
  if (p.isWithin(h, path)) return p.join('~', p.relative(path, from: h));
  return path;
}

/// Every video in the video folders with its history and frame, as it
/// changes (V-07).
final libraryVideosProvider = StreamProvider.autoDispose<List<LibraryVideo>>((
  ref,
) async* {
  Directory? thumbnails;
  try {
    thumbnails = await ref.watch(thumbnailsDirProvider.future);
  } on Object {
    thumbnails = null;
  }
  final dao = ref.watch(appDatabaseProvider).videoDao;
  yield* dao.watchLibrary().map(
    (rows) => [
      for (final row in rows) libraryVideo(row, thumbnails: thumbnails),
    ],
  );
});
