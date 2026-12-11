import 'package:drift/drift.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/db/tables.dart';

part 'playlist_dao.g.dart';

/// Data access for playlists, playlist items, and persisted queue state.
@DriftAccessor(tables: [Playlists, PlaylistItems, QueueState])
class PlaylistDao extends DatabaseAccessor<AppDatabase>
    with _$PlaylistDaoMixin {
  PlaylistDao(super.attachedDatabase);

  Future<List<Playlist>> listPlaylists() => select(playlists).get();

  Future<QueueStateData?> getQueueState() {
    return (select(queueState)..where((t) => t.id.equals(1))).getSingleOrNull();
  }

  Future<void> saveQueueState(QueueStateCompanion entry) {
    return into(queueState).insertOnConflictUpdate(entry);
  }
}
