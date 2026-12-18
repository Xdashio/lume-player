import 'package:drift/drift.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/db/tables.dart';

part 'video_dao.g.dart';

/// What the scan knows of a file already in the library.
typedef KnownVideo = ({int mtime, int size});

/// A video in the library with what was watched of it, if anything.
typedef VideoWithHistory = ({VideoItem item, MediaFile? history});

/// Data access for video folders and the videos found in them (V-06).
@DriftAccessor(tables: [VideoFolders, VideoItems, MediaFiles])
class VideoDao extends DatabaseAccessor<AppDatabase> with _$VideoDaoMixin {
  VideoDao(super.attachedDatabase);

  Future<List<VideoFolder>> listFolders() => select(videoFolders).get();

  Stream<List<VideoFolder>> watchFolders() => (select(
    videoFolders,
  )..orderBy([(t) => OrderingTerm.asc(t.path)])).watch();

  Future<void> addFolder(String path) => into(videoFolders).insert(
    VideoFoldersCompanion.insert(path: path),
    mode: InsertMode.insertOrIgnore,
  );

  Future<VideoFolder?> folderByPath(String path) => (select(
    videoFolders,
  )..where((t) => t.path.equals(path))).getSingleOrNull();

  /// Removes folder [id]; its videos go with it.
  Future<int> deleteFolder(int id) =>
      (delete(videoFolders)..where((t) => t.id.equals(id))).go();

  Future<void> markScanned(int folderId, DateTime at) =>
      (update(videoFolders)..where((t) => t.id.equals(folderId))).write(
        VideoFoldersCompanion(lastScanAt: Value(at)),
      );

  /// Stored mtime and size of every video in [folderIds], by path.
  Future<Map<String, KnownVideo>> known(Iterable<int> folderIds) async {
    final ids = folderIds.toList();
    if (ids.isEmpty) return const {};
    final rows = await (select(
      videoItems,
    )..where((t) => t.folderId.isIn(ids))).get();
    return {for (final r in rows) r.path: (mtime: r.mtime, size: r.size)};
  }

  /// Adds the video at [entry]'s path, or updates it, keeping when it
  /// was first found.
  Future<void> upsertItem(VideoItemsCompanion entry) => into(videoItems).insert(
    entry,
    onConflict: DoUpdate(
      (_) => entry.copyWith(addedAt: const Value.absent()),
      target: [videoItems.path],
    ),
  );

  /// Removes the videos at [paths]; returns how many went.
  Future<int> deleteItemsAt(Iterable<String> paths) async {
    final list = paths.toList();
    var removed = 0;
    for (var i = 0; i < list.length; i += 500) {
      final chunk = list.sublist(i, (i + 500).clamp(0, list.length));
      removed += await (delete(
        videoItems,
      )..where((t) => t.path.isIn(chunk))).go();
    }
    return removed;
  }

  /// Every video in the library with its watch history, as it changes.
  Stream<List<VideoWithHistory>> watchLibrary() {
    final query = select(videoItems).join([
      leftOuterJoin(
        mediaFiles,
        mediaFiles.mediaKey.equalsExp(videoItems.mediaKey),
      ),
    ]);
    return query.watch().map(
      (rows) => [
        for (final row in rows)
          (
            item: row.readTable(videoItems),
            history: row.readTableOrNull(mediaFiles),
          ),
      ],
    );
  }
}
