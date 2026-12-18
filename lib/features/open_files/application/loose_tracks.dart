import 'dart:isolate';

import 'package:lume/data/db/daos/library_dao.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/library_scanner.dart';

/// Whether this track is a song opened from a file outside the music
/// library (docs/07 — Opening music files). It plays like any other
/// song but isn't in the database: no play count, no playlists, no album
/// or artist page, and it isn't kept in the saved queue.
extension LooseTrack on Track {
  bool get isLoose => id < 0;
}

/// Next id for a song outside the library; they count down from -1 so
/// they never meet a database id.
var _nextLooseId = -1;

/// The songs at [paths], in order: the library's own row when the song is
/// in the library, otherwise one read from the file's tags off the UI
/// isolate (titled by its file name when the tags can't be read).
Future<List<Track>> tracksForFiles(LibraryDao dao, List<String> paths) async {
  final known = {for (final t in await dao.tracksAt(paths)) t.path: t};
  final missing = [
    for (final path in paths)
      if (!known.containsKey(path)) path,
  ];
  final read = missing.isEmpty
      ? const <ScannedTrack>[]
      : await Isolate.run(
          () => [
            for (final path in missing)
              ScannedTrack.read(folderId: 0, path: path, mtime: 0),
          ],
        );
  final loose = {for (final s in read) s.path: _looseTrack(s)};
  return [for (final path in paths) known[path] ?? loose[path]!];
}

Track _looseTrack(ScannedTrack s) => Track(
  id: _nextLooseId--,
  path: s.path,
  folderId: 0,
  mtime: 0,
  title: s.title,
  artist: s.artist,
  albumArtist: s.albumArtist,
  album: s.album,
  albumId: 0,
  artistId: 0,
  trackNo: s.trackNo,
  discNo: s.discNo,
  year: s.year,
  durationMs: s.durationMs,
  genre: s.genre,
  codec: s.codec,
  sampleRate: s.sampleRate,
  bitrate: s.bitrate,
  hasEmbeddedLyrics: s.hasEmbeddedLyrics,
  playCount: 0,
);
