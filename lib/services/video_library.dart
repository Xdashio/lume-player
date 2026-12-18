import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:lume/data/db/daos/video_dao.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/settings_service.dart' show appDatabaseProvider;
import 'package:lume/services/video_scanner.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'video_library.g.dart';

/// Scans [roots] given what is [known]; tests pass a fake.
typedef VideoFolderScanner = Future<VideoScan> Function(
  List<VideoRoot> roots,
  Map<String, KnownVideo> known,
);

/// What a scan changed.
typedef VideoScanSummary = ({int files, int updated, int removed});

/// The video library (V-06): watched folders, and every video in them,
/// sorted into movies, episodes and other videos by file name.
class VideoLibraryService {
  VideoLibraryService(this._db, {VideoFolderScanner? scanner, this.log})
    : _scanner = scanner ?? scanVideoFolders;

  final AppDatabase _db;
  final VideoFolderScanner _scanner;

  /// Where scan notes go; null drops them. The app sets it on launch.
  void Function(String message)? log;

  final _scanning = StreamController<bool>.broadcast();
  Future<VideoScanSummary>? _running;
  bool _again = false;

  /// Whether a scan is running, as it changes.
  Stream<bool> get scanningChanges => _scanning.stream;

  /// Whether a scan is running now.
  bool get scanning => _running != null;

  Future<List<VideoFolder>> folders() => _db.videoDao.listFolders();

  /// Watches [path] and scans it. Adding a folder already watched just
  /// scans again.
  Future<VideoFolder> addFolder(String path) async {
    final normal = p.normalize(p.absolute(path));
    if (!Directory(normal).existsSync()) {
      throw FileSystemException('Folder not found', normal);
    }
    await _db.videoDao.addFolder(normal);
    final folder = (await _db.videoDao.folderByPath(normal))!;
    unawaited(scanAll().then((_) {}, onError: (Object _) {}));
    return folder;
  }

  /// Stops watching folder [id]; its videos leave the library. What was
  /// watched stays in history.
  Future<void> removeFolder(int id) => _db.videoDao.deleteFolder(id);

  /// Scans every folder. A call during a scan waits for it and then
  /// scans once more, so nothing added meanwhile is missed.
  Future<VideoScanSummary> scanAll() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    final next = _running = _loop();
    _scanning.add(true);
    return next;
  }

  Future<VideoScanSummary> _loop() async {
    try {
      var updated = 0;
      var removed = 0;
      VideoScanSummary last;
      do {
        _again = false;
        last = await _once();
        updated += last.updated;
        removed += last.removed;
      } while (_again);
      return (files: last.files, updated: updated, removed: removed);
    } finally {
      _running = null;
      _scanning.add(false);
    }
  }

  Future<VideoScanSummary> _once() async {
    final dao = _db.videoDao;
    final roots = [
      for (final f in await dao.listFolders()) (id: f.id, path: f.path),
    ];
    if (roots.isEmpty) return (files: 0, updated: 0, removed: 0);
    final known = await dao.known(roots.map((r) => r.id));
    final scan = await _scanner(roots, known);
    var removed = 0;
    await _db.transaction(() async {
      for (final video in scan.found) {
        final kind = classifyVideo(video.path);
        await dao.upsertItem(
          VideoItemsCompanion.insert(
            path: video.path,
            folderId: video.folderId,
            mediaKey: video.mediaKey,
            size: video.size,
            mtime: video.mtime,
            kind: kind.kind,
            title: kind.title,
            year: Value(kind.year),
            season: Value(kind.season),
            episode: Value(kind.episode),
          ),
        );
      }
      if (scan.vanished.isNotEmpty) {
        removed = await dao.deleteItemsAt(scan.vanished);
      }
    });
    final now = DateTime.now();
    for (final root in roots) {
      if (scan.missingRoots.contains(root.id)) {
        log?.call('video folder not found, videos kept: ${root.path}');
      } else {
        await dao.markScanned(root.id, now);
      }
    }
    log?.call(
      'video scan: ${scan.files} files, ${scan.found.length} new or '
      'changed, $removed gone',
    );
    return (files: scan.files, updated: scan.found.length, removed: removed);
  }

  Future<void> dispose() => _scanning.close();
}

/// The video library service over the app database.
@Riverpod(keepAlive: true)
VideoLibraryService videoLibraryService(Ref ref) {
  final service = VideoLibraryService(ref.watch(appDatabaseProvider));
  ref.onDispose(service.dispose);
  return service;
}

/// Watched video folders, by path. Written by hand: the generator can't
/// see drift's row classes.
final videoFolderListProvider = StreamProvider.autoDispose<List<VideoFolder>>(
  (ref) => ref.watch(appDatabaseProvider).videoDao.watchFolders(),
);

/// Whether the video folders are being scanned.
@riverpod
Stream<bool> videoScanning(Ref ref) async* {
  final service = ref.watch(videoLibraryServiceProvider);
  yield service.scanning;
  yield* service.scanningChanges;
}

/// Every video in the library with its watch history, as it changes.
final videoLibraryProvider = StreamProvider.autoDispose<List<VideoWithHistory>>(
  (ref) => ref.watch(appDatabaseProvider).videoDao.watchLibrary(),
);
