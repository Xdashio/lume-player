import 'package:drift/drift.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/data/db/tables.dart';

part 'lyrics_dao.g.dart';

/// Data access for cached lyrics.
@DriftAccessor(tables: [Lyrics])
class LyricsDao extends DatabaseAccessor<AppDatabase> with _$LyricsDaoMixin {
  LyricsDao(super.attachedDatabase);

  Future<Lyric?> getForTrack(int trackId) {
    return (select(
      lyrics,
    )..where((t) => t.trackId.equals(trackId))).getSingleOrNull();
  }

  Future<void> upsertLyrics(LyricsCompanion entry) {
    return into(lyrics).insertOnConflictUpdate(entry);
  }
}
