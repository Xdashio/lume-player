import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/player_engine.dart';

/// The queue as saved in `queue_state` (docs/03), to bring it back on
/// launch.
@immutable
class QueueSnapshot {
  const QueueSnapshot({
    required this.trackIds,
    required this.index,
    this.position = Duration.zero,
    this.shuffle = false,
    this.repeat = QueueRepeat.off,
    this.playedAt,
  });

  /// The songs in play order.
  final List<int> trackIds;

  /// Which of [trackIds] plays now.
  final int index;

  /// Where in that song the music was.
  final Duration position;
  final bool shuffle;
  final QueueRepeat repeat;

  /// When music last played; null in a queue saved before it was kept.
  final DateTime? playedAt;
}

/// Reads and writes the one `queue_state` row (id 1).
class QueueStore {
  const QueueStore(this._db);

  final AppDatabase _db;

  Future<QueueSnapshot?> load() async {
    final row = await (_db.select(
      _db.queueState,
    )..where((q) => q.id.equals(1))).getSingleOrNull();
    if (row == null) return null;
    final ids = <int>[];
    try {
      for (final id in jsonDecode(row.trackIds) as List<dynamic>) {
        if (id is int) ids.add(id);
      }
    } on FormatException {
      return null;
    }
    return QueueSnapshot(
      trackIds: ids,
      index: row.currentIndex,
      position: Duration(milliseconds: row.positionMs),
      shuffle: row.shuffle,
      repeat: QueueRepeat.values.asNameMap()[row.repeat] ?? QueueRepeat.off,
      playedAt: row.playedAt,
    );
  }

  Future<void> save(QueueSnapshot queue) => _db
      .into(_db.queueState)
      .insertOnConflictUpdate(
        QueueStateCompanion.insert(
          id: const Value(1),
          trackIds: Value(jsonEncode(queue.trackIds)),
          currentIndex: Value(queue.index),
          positionMs: Value(queue.position.inMilliseconds),
          shuffle: Value(queue.shuffle),
          repeat: Value(queue.repeat.name),
          playedAt: Value(queue.playedAt),
        ),
      );

  /// The saved songs that are still in the library, in [ids] order (a
  /// song can be in the queue twice). Each kept position maps to its
  /// place in [ids] through the returned `from` list.
  Future<({List<Track> tracks, List<int> from})> tracksFor(
    List<int> ids,
  ) async {
    if (ids.isEmpty) return (tracks: <Track>[], from: <int>[]);
    final rows = await (_db.select(
      _db.tracks,
    )..where((t) => t.id.isIn(ids.toSet()))).get();
    final byId = {for (final t in rows) t.id: t};
    final tracks = <Track>[];
    final from = <int>[];
    for (var i = 0; i < ids.length; i++) {
      final track = byId[ids[i]];
      if (track == null) continue;
      tracks.add(track);
      from.add(i);
    }
    return (tracks: tracks, from: from);
  }
}

/// The moves that turn [from] into [to] (both the same entries, in
/// another order), each as (from index, final index), applied in order.
/// Entries already in place don't move.
List<(int, int)> planMoves<T>(List<T> from, List<T> to) {
  assert(from.length == to.length, 'the same entries in both');
  final list = [...from];
  final moves = <(int, int)>[];
  for (var i = 0; i < to.length; i++) {
    final j = list.indexOf(to[i], i);
    if (j == -1 || j == i) continue;
    moves.add((j, i));
    list
      ..removeAt(j)
      ..insert(i, to[i]);
  }
  return moves;
}
