import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:lume/data/db/database.dart';
import 'package:lume/services/art_palette.dart';
import 'package:lume/services/cover_art.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'library_service.g.dart';

/// How far the music scan is (docs/03 — Scanning, step 6).
@immutable
class ScanProgress {
  const ScanProgress({this.running = false, this.scanned = 0, this.total = 0});

  static const idle = ScanProgress();

  final bool running;

  /// Files looked at so far, unchanged ones included.
  final int scanned;

  /// Music files found in the folders being scanned.
  final int total;

  @override
  bool operator ==(Object other) =>
      other is ScanProgress &&
      other.running == running &&
      other.scanned == scanned &&
      other.total == total;

  @override
  int get hashCode => Object.hash(running, scanned, total);

  @override
  String toString() => 'ScanProgress($scanned/$total, running: $running)';
}

/// What a finished scan changed.
@immutable
class ScanSummary {
  const ScanSummary({
    required this.files,
    required this.updated,
    required this.removed,
  });

  /// Music files found.
  final int files;

  /// Tracks added or read again because the file changed.
  final int updated;

  /// Tracks whose files are gone.
  final int removed;

  @override
  String toString() => '$files files, $updated new or changed, $removed gone';
}

/// Finds and caches the cover of the album made of these tracks and
/// returns its key, or null (P5-02, see `cover_art.dart`).
typedef CoverFinder = Future<String?> Function(List<String> trackPaths);

/// Runs one scan; tests swap in a same-isolate scanner.
typedef LibraryScanner = Stream<ScanMessage> Function(
  List<ScanRoot> roots,
  Map<String, int> known,
);

/// The music library: watched folders and the scan that fills `tracks`,
/// `albums` and `artists` from them (P5-01, docs/03 — Scanning).
class LibraryService {
  LibraryService(
    this._db, {
    this._scanner = scanInIsolate,
    this._findCover,
    this._log,
  });

  final AppDatabase _db;
  final LibraryScanner _scanner;
  final CoverFinder? _findCover;
  final void Function(String message)? _log;

  final _progress = StreamController<ScanProgress>.broadcast();
  ScanProgress _current = ScanProgress.idle;
  Future<ScanSummary>? _running;
  bool _again = false;

  /// Scan progress as it changes; [current] has the latest value.
  Stream<ScanProgress> get progress => _progress.stream;
  ScanProgress get current => _current;

  Future<List<LibraryFolder>> folders() => _db.libraryDao.listFolders();

  /// Watches [path] and starts a scan. Adding a folder already watched
  /// just scans again. Returns the folder.
  Future<LibraryFolder> addFolder(String path) async {
    final normal = p.normalize(p.absolute(path));
    if (!Directory(normal).existsSync()) {
      throw FileSystemException('Folder not found', normal);
    }
    await _db.libraryDao.addFolder(normal);
    final folder = (await _db.libraryDao.folderByPath(normal))!;
    unawaited(scanAll().then((_) {}, onError: (Object _) {}));
    return folder;
  }

  /// Stops watching folder [id]; its tracks leave the library.
  Future<void> removeFolder(int id) async {
    await _db.transaction(() async {
      // Tracks go with the folder (cascade), then their empty albums.
      await _db.libraryDao.deleteFolder(id);
      await _db.libraryDao.deleteOrphans();
    });
  }

  /// Scans every watched folder. While a scan runs, a call waits for it
  /// and then scans once more, so nothing added meanwhile is missed; the
  /// summary then counts both.
  Future<ScanSummary> scanAll() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _scanLoop();
  }

  Future<ScanSummary> _scanLoop() async {
    try {
      var updated = 0;
      var removed = 0;
      ScanSummary last;
      do {
        _again = false;
        last = await _scanOnce();
        updated += last.updated;
        removed += last.removed;
      } while (_again);
      return ScanSummary(files: last.files, updated: updated, removed: removed);
    } finally {
      _running = null;
      _emit(ScanProgress(scanned: _current.scanned, total: _current.total));
    }
  }

  Future<ScanSummary> _scanOnce() async {
    final clock = Stopwatch()..start();
    final dao = _db.libraryDao;
    final roots = [
      for (final f in await dao.listFolders()) (id: f.id, path: f.path),
    ];
    final known = await dao.trackMtimes(roots.map((r) => r.id));
    _emit(const ScanProgress(running: true));

    var files = 0;
    var updated = 0;
    var removed = 0;
    var missing = const <int>[];
    final artistIds = <String, int>{};
    final albumIds = <(String, String), int>{};
    final touched = <int>{};
    await for (final message in _scanner(roots, known)) {
      switch (message) {
        case ScanTotal(:final total, :final missingRoots):
          files = total;
          missing = missingRoots;
          _emit(ScanProgress(running: true, total: total));
        case ScanCount(:final scanned):
          _emit(ScanProgress(running: true, scanned: scanned, total: files));
        case ScanTracks(:final tracks, :final scanned):
          await _db.transaction(() async {
            for (final t in tracks) {
              final artistId = artistIds[t.artist] ??= await dao.artistId(
                t.artist,
              );
              final albumId = albumIds[(t.album, t.albumArtist)] ??= await dao
                  .albumId(t.album, t.albumArtist, t.year);
              await dao.upsertTrack(_row(t, artistId, albumId));
              touched.add(albumId);
            }
          });
          updated += tracks.length;
          _emit(ScanProgress(running: true, scanned: scanned, total: files));
        case ScanDone(:final vanished):
          await _db.transaction(() async {
            if (vanished.isNotEmpty) {
              removed = await dao.deleteTracksAt(vanished);
            }
            // A changed file can move a track to another album.
            await dao.deleteOrphans();
          });
      }
    }
    await _covers(touched);
    final now = DateTime.now();
    for (final root in roots) {
      if (!missing.contains(root.id)) await dao.markScanned(root.id, now);
    }
    final summary = ScanSummary(
      files: files,
      updated: updated,
      removed: removed,
    );
    final seconds = (clock.elapsedMilliseconds / 1000).toStringAsFixed(1);
    _log?.call('scan done: $summary in $seconds s');
    for (final id in missing) {
      final path = roots.firstWhere((r) => r.id == id).path;
      _log?.call('folder not found, tracks kept: $path');
    }
    return summary;
  }

  /// Gives albums whose tracks changed a cover, once per album: an album
  /// that already has one keeps it and passes it to its new tracks.
  Future<void> _covers(Set<int> albumIds) async {
    final find = _findCover;
    if (find == null || albumIds.isEmpty) return;
    final dao = _db.libraryDao;
    // Albums emptied by this scan are gone from the map.
    final art = await dao.albumArt(albumIds);
    var found = 0;
    for (final MapEntry(key: id, value: known) in art.entries) {
      final hash = known ?? await _tryFind(find, await dao.albumTrackPaths(id));
      if (hash == null) continue;
      await dao.setAlbumArt(id, hash);
      if (known == null) found++;
    }
    if (found > 0) _log?.call('covers found: $found');
  }

  Future<String?> _tryFind(CoverFinder find, List<String> paths) async {
    if (paths.isEmpty) return null;
    try {
      return await find(paths);
    } on Object catch (e) {
      _log?.call('cover failed: ${paths.first}: $e');
      return null;
    }
  }

  TracksCompanion _row(ScannedTrack t, int artistId, int albumId) =>
      TracksCompanion.insert(
        path: t.path,
        folderId: t.folderId,
        mtime: t.mtime,
        title: t.title,
        artist: t.artist,
        albumArtist: t.albumArtist,
        album: t.album,
        albumId: albumId,
        artistId: artistId,
        durationMs: t.durationMs,
        trackNo: Value(t.trackNo),
        discNo: Value(t.discNo),
        year: Value(t.year),
        genre: Value(t.genre),
        codec: Value(t.codec),
        sampleRate: Value(t.sampleRate),
        bitrate: Value(t.bitrate),
        hasEmbeddedLyrics: Value(t.hasEmbeddedLyrics),
      );

  void _emit(ScanProgress value) {
    if (value == _current) return;
    _current = value;
    if (!_progress.isClosed) _progress.add(value);
  }

  Future<void> dispose() => _progress.close();
}

@Riverpod(keepAlive: true)
LibraryService libraryService(Ref ref) {
  final log = ref.watch(loggingServiceProvider);
  final service = LibraryService(
    ref.watch(appDatabaseProvider),
    findCover: (paths) async =>
        findCoverInIsolate(paths, await ref.read(coverArtDirProvider.future)),
    log: (message) => unawaited(log.info('library', message)),
  );
  ref.onDispose(service.dispose);
  return service;
}

/// `<appCache>/art`, where album covers are cached (P5-02).
@Riverpod(keepAlive: true)
Future<String> coverArtDir(Ref ref) async => (await coverArtDirectory()).path;

/// The colours of cover [hash] (D-14), or null when it has none.
@Riverpod(keepAlive: true)
Future<ArtPalette?> artPalette(Ref ref, String hash) async =>
    loadPaletteInIsolate(await ref.watch(coverArtDirProvider.future), hash);

/// Scan progress for the UI.
@Riverpod(keepAlive: true)
Stream<ScanProgress> libraryScanProgress(Ref ref) async* {
  final service = ref.watch(libraryServiceProvider);
  yield service.current;
  yield* service.progress;
}
