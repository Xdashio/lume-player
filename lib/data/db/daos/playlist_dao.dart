import 'package:drift/drift.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/db/tables.dart';

part 'playlist_dao.g.dart';

/// Data access for playlists, playlist items, and persisted queue state.
@DriftAccessor(tables: [Playlists, PlaylistItems, QueueState, Tracks])
class PlaylistDao extends DatabaseAccessor<AppDatabase>
    with _$PlaylistDaoMixin {
  PlaylistDao(super.attachedDatabase);

  Future<List<Playlist>> listPlaylists() => select(playlists).get();

  /// One playlist, or null once it's gone.
  Stream<Playlist?> watchPlaylist(int id) =>
      (select(playlists)..where((t) => t.id.equals(id))).watchSingleOrNull();

  Future<Playlist?> playlistById(int id) =>
      (select(playlists)..where((t) => t.id.equals(id))).getSingleOrNull();

  /// Every playlist with its song count, length and first covers, by
  /// name (docs/07 · Playlists). Re-emits when a playlist or one of its
  /// songs changes.
  Stream<List<PlaylistSummary>> watchPlaylists() => customSelect(
    'SELECT p.id, p.name, p.created_at, p.updated_at, '
    'COUNT(pi.id) AS track_count, '
    'COALESCE(SUM(t.duration_ms), 0) AS duration_ms, '
    // The first different covers in playlist order, for its mosaic.
    "(SELECT GROUP_CONCAT(h, '|') FROM ( "
    'SELECT t2.art_hash AS h FROM playlist_items pi2 '
    'JOIN tracks t2 ON t2.id = pi2.track_id '
    'WHERE pi2.playlist_id = p.id AND t2.art_hash IS NOT NULL '
    'GROUP BY t2.art_hash ORDER BY MIN(pi2.position) '
    'LIMIT $playlistCoverLimit)) AS art_hashes '
    'FROM playlists p '
    'LEFT JOIN playlist_items pi ON pi.playlist_id = p.id '
    'LEFT JOIN tracks t ON t.id = pi.track_id '
    'GROUP BY p.id ORDER BY p.name COLLATE NOCASE, p.id',
    readsFrom: {playlists, playlistItems, tracks},
  ).watch().map((rows) => [for (final row in rows) _summary(row)]);

  /// The songs of playlist [id], in order, each with the id of its row in
  /// `playlist_items`: the handle for taking it out or moving it.
  Stream<List<PlaylistTrack>> watchPlaylistTracks(int id) =>
      _tracksOf(id).watch().map(_entries);

  /// The same as [watchPlaylistTracks], once, for writing the playlist
  /// out (P6-04).
  Future<List<PlaylistTrack>> playlistTracks(int id) async =>
      _entries(await _tracksOf(id).get());

  Selectable<QueryRow> _tracksOf(int id) => customSelect(
    'SELECT pi.id AS item_id, t.* FROM playlist_items pi '
    'JOIN tracks t ON t.id = pi.track_id '
    'WHERE pi.playlist_id = ?1 ORDER BY pi.position, pi.id',
    variables: [Variable.withInt(id)],
    readsFrom: {playlistItems, tracks},
  );

  List<PlaylistTrack> _entries(List<QueryRow> rows) => [
    for (final row in rows)
      PlaylistTrack(
        itemId: row.read<int>('item_id'),
        track: tracks.map(row.data),
      ),
  ];

  /// Adds a playlist called [name], stamped [now]. Returns its id.
  Future<int> createPlaylist(String name, DateTime now) => into(playlists)
      .insert(
        PlaylistsCompanion.insert(
          name: name,
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

  Future<void> renamePlaylist(int id, String name, DateTime now) =>
      (update(playlists)..where((t) => t.id.equals(id))).write(
        PlaylistsCompanion(name: Value(name), updatedAt: Value(now)),
      );

  /// Deletes playlist [id]; its items go with it (cascade).
  Future<void> deletePlaylist(int id) =>
      (delete(playlists)..where((t) => t.id.equals(id))).go();

  /// Appends [trackIds] to playlist [id] (the same song can be in a
  /// playlist twice) and stamps it. Returns the new rows' ids, in order,
  /// so the add can be undone (UX-05).
  Future<List<int>> addTracks(int id, List<int> trackIds, DateTime now) async {
    if (trackIds.isEmpty) return const [];
    return transaction(() async {
      final last =
          await (select(playlistItems)
                ..where((t) => t.playlistId.equals(id))
                ..orderBy([
                  (t) => OrderingTerm.desc(t.position),
                  (t) => OrderingTerm.desc(t.id),
                ])
                ..limit(1))
              .getSingleOrNull();
      var position = (last?.position ?? -1) + 1;
      final ids = <int>[
        for (final trackId in trackIds)
          await into(playlistItems).insert(
            PlaylistItemsCompanion.insert(
              playlistId: id,
              trackId: trackId,
              position: position++,
            ),
          ),
      ];
      await touch(id, now);
      return ids;
    });
  }

  /// Takes the rows [itemIds] out of playlist [id] at once (Undo of an
  /// add) and closes the gaps.
  Future<void> removeItems(int id, List<int> itemIds, DateTime now) async {
    if (itemIds.isEmpty) return;
    await transaction(() async {
      await (delete(
        playlistItems,
      )..where((t) => t.id.isIn(itemIds) & t.playlistId.equals(id))).go();
      await renumber(id);
      await touch(id, now);
    });
  }

  /// Puts songs back into playlist [id] at the places they had (Undo of a
  /// removal, UX-05). [rows] are (position, track id) pairs as they were
  /// before the removal; the songs from each place on move down.
  Future<void> insertAt(
    int id,
    List<(int position, int trackId)> rows,
    DateTime now,
  ) async {
    if (rows.isEmpty) return;
    final sorted = [...rows]..sort((a, b) => a.$1.compareTo(b.$1));
    await transaction(() async {
      for (final (position, trackId) in sorted) {
        await customUpdate(
          'UPDATE playlist_items SET position = position + 1 '
          'WHERE playlist_id = ?1 AND position >= ?2',
          variables: [Variable.withInt(id), Variable.withInt(position)],
          updates: {playlistItems},
        );
        await into(playlistItems).insert(
          PlaylistItemsCompanion.insert(
            playlistId: id,
            trackId: trackId,
            position: position,
          ),
        );
      }
      await renumber(id);
      await touch(id, now);
    });
  }

  /// Takes the row [itemId] out of playlist [id] and closes the gap it
  /// leaves in the positions.
  Future<void> removeItem(int id, int itemId, DateTime now) async {
    await (delete(
      playlistItems,
    )..where((t) => t.id.equals(itemId) & t.playlistId.equals(id))).go();
    await renumber(id);
    await touch(id, now);
  }

  /// Numbers the rows of playlist [id] 0, 1, 2 … in their current order,
  /// so positions stay a gapless run after a removal.
  Future<void> renumber(int id) async {
    final rows =
        await (select(playlistItems)
              ..where((t) => t.playlistId.equals(id))
              ..orderBy([
                (t) => OrderingTerm.asc(t.position),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    await _writePositions([
      for (var i = 0; i < rows.length; i++) (rows[i].id, i),
    ]);
  }

  /// Puts the rows of playlist [id] in the order of [orderedItemIds],
  /// numbered from 0. Ids of another playlist are ignored, and a row
  /// missing from the list (added meanwhile) keeps its place after the
  /// ones given.
  Future<void> setOrder(int id, List<int> orderedItemIds, DateTime now) async {
    final rows = await (select(
      playlistItems,
    )..where((t) => t.playlistId.equals(id))).get();
    final mine = {for (final row in rows) row.id};
    final wanted = orderedItemIds.toSet();
    final order = [
      for (final itemId in orderedItemIds)
        if (mine.contains(itemId)) itemId,
      for (final row in rows)
        if (!wanted.contains(row.id)) row.id,
    ];
    await _writePositions([
      for (var i = 0; i < order.length; i++) (order[i], i),
    ]);
    await touch(id, now);
  }

  Future<void> _writePositions(List<(int itemId, int position)> rows) =>
      batch((b) {
        for (final (itemId, position) in rows) {
          b.update(
            playlistItems,
            PlaylistItemsCompanion(position: Value(position)),
            where: (t) => t.id.equals(itemId),
          );
        }
      });

  /// Stamps playlist [id] as changed now.
  Future<void> touch(int id, DateTime now) =>
      (update(playlists)..where((t) => t.id.equals(id))).write(
        PlaylistsCompanion(updatedAt: Value(now)),
      );

  Future<QueueStateData?> getQueueState() {
    return (select(queueState)..where((t) => t.id.equals(1))).getSingleOrNull();
  }

  Future<void> saveQueueState(QueueStateCompanion entry) {
    return into(queueState).insertOnConflictUpdate(entry);
  }

  PlaylistSummary _summary(QueryRow row) => PlaylistSummary(
    id: row.read<int>('id'),
    name: row.read<String>('name'),
    createdAt: row.read<DateTime>('created_at'),
    updatedAt: row.read<DateTime>('updated_at'),
    trackCount: row.read<int>('track_count'),
    durationMs: row.read<int>('duration_ms'),
    artHashes: [
      for (final hash in (row.readNullable<String>('art_hashes') ?? '').split(
        '|',
      ))
        if (hash.isNotEmpty) hash,
    ],
  );
}

/// Covers in a playlist's mosaic (D-15).
const playlistCoverLimit = 4;

/// A playlist as the Playlists list shows it: its songs' count and
/// length (docs/07 · Playlists).
class PlaylistSummary {
  const PlaylistSummary({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.updatedAt,
    required this.trackCount,
    required this.durationMs,
    this.artHashes = const [],
  });

  final int id;
  final String name;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Songs in it, counting a song listed twice twice.
  final int trackCount;
  final int durationMs;

  /// The first [playlistCoverLimit] different album covers, in playlist
  /// order, for its mosaic in the sidebar and on the Playlists page.
  final List<String> artHashes;
}

/// One song in a playlist: the track itself and the id of its row in
/// `playlist_items`, which is what removal and reordering act on.
class PlaylistTrack {
  const PlaylistTrack({required this.itemId, required this.track});

  final int itemId;
  final Track track;
}
