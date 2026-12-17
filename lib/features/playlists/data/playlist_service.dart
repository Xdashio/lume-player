import 'dart:io';

import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/db/daos/library_dao.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/playlists/data/m3u.dart';
import 'package:lume/services/settings_service.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'playlist_service.g.dart';

/// What an .m3u import made: the new playlist and how much of the file
/// Lume could use (P6-04, docs/07 · Playlists).
@immutable
class M3uImport {
  const M3uImport({
    required this.playlistId,
    required this.name,
    required this.added,
    required this.missing,
  });

  /// The playlist the import created.
  final int playlistId;

  /// Its name, taken from the file.
  final String name;

  /// Songs found in the library and added, in the file's order.
  final int added;

  /// Entries left out: files Lume doesn't know (not in the library, or
  /// gone from disk).
  final int missing;
}

/// The user's playlists: the `playlists` / `playlist_items` rows
/// (docs/03) and the .m3u files that carry them out and bring them in
/// (docs/07 · Playlists).
///
/// Every call answers with a `Result`; nothing throws at its caller.
class PlaylistService {
  /// Creates the service over [_db]; [now] stamps the rows (tests pass
  /// their own clock).
  /// [windows] says whether paths compare the Windows way (any letter
  /// case, either slash); it defaults to the platform.
  PlaylistService(this._db, {DateTime Function()? now, bool? windows})
    : _now = now ?? DateTime.now,
      _windows = windows ?? Platform.isWindows;

  final AppDatabase _db;
  final DateTime Function() _now;
  final bool _windows;

  PlaylistDao get _playlists => _db.playlistDao;
  LibraryDao get _library => _db.libraryDao;

  /// A playlist called [name] to put songs in. A blank name is refused.
  Future<Result<int, LumeError>> create(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return _fail(LumeErrorCode.invalidSetting, 'No name');
    return _dbGuard(() => _playlists.createPlaylist(clean, _now()));
  }

  /// Renames playlist [id]; a blank name is refused.
  Future<Result<void, LumeError>> rename(int id, String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return _fail(LumeErrorCode.invalidSetting, 'No name');
    return _dbGuard(() => _playlists.renamePlaylist(id, clean, _now()));
  }

  /// Deletes playlist [id]; its songs stay in the library.
  Future<Result<void, LumeError>> delete(int id) =>
      _dbGuard(() => _playlists.deletePlaylist(id));

  /// Appends the songs [trackIds] to playlist [id] and returns the new
  /// rows' ids (their count is how many were added; [removeItems] undoes
  /// the add). A song already in the playlist is added again.
  Future<Result<List<int>, LumeError>> addTracks(
    int id,
    List<int> trackIds,
  ) async {
    if (trackIds.isEmpty) return const Result.success([]);
    return _dbGuard(() => _playlists.addTracks(id, trackIds, _now()));
  }

  /// Takes the rows [itemIds] out of playlist [id] (Undo of [addTracks]).
  Future<Result<void, LumeError>> removeItems(int id, List<int> itemIds) =>
      _dbGuard(() => _playlists.removeItems(id, itemIds, _now()));

  /// Puts songs back at the places they had: [rows] are (position,
  /// track id) pairs from before a removal (its Undo).
  Future<Result<void, LumeError>> restoreItems(
    int id,
    List<(int position, int trackId)> rows,
  ) => _dbGuard(() => _playlists.insertAt(id, rows, _now()));

  /// Takes the row [itemId] out of playlist [id]; the songs after it
  /// move up a place.
  Future<Result<void, LumeError>> removeTrack(int id, int itemId) =>
      _dbGuard(() => _playlists.removeItem(id, itemId, _now()));

  /// Puts the rows of playlist [id] in [orderedItemIds]'s order (the
  /// drag on the playlist page, docs/07).
  Future<Result<void, LumeError>> reorder(int id, List<int> orderedItemIds) =>
      _dbGuard(() => _playlists.setOrder(id, orderedItemIds, _now()));

  /// Reads the .m3u at [path] and makes a playlist from it, named after
  /// the file. Each entry is resolved against the folder the file is in,
  /// so relative paths (and ones written on Windows) work; entries that
  /// aren't songs of the library are left out and counted in
  /// [M3uImport.missing].
  Future<Result<M3uImport, LumeError>> importM3u(String path) async {
    final String text;
    try {
      final file = File(path);
      if (!file.existsSync()) {
        return _fail(LumeErrorCode.fileNotFound, path);
      }
      text = decodeM3u(await file.readAsBytes());
    } on Object catch (e) {
      return _fail(LumeErrorCode.fileNotFound, path, e);
    }

    final baseDir = p.dirname(p.absolute(path));
    final wanted = [
      for (final entry in parseM3u(text))
        resolveM3uEntry(entry, baseDir: baseDir),
    ];
    final name = p.basenameWithoutExtension(path).trim();
    if (name.isEmpty) return _fail(LumeErrorCode.invalidSetting, 'No name');
    try {
      // On Windows `C:\Music\a.mp3` and `c:/music/A.MP3` are one file,
      // so every library path is compared by its folded form.
      final known = _windows
          ? await _library.listTracks()
          : await _library.tracksAt(wanted);
      final byPath = {for (final track in known) _pathKey(track.path): track};
      final ids = <int>[];
      var missing = 0;
      for (final wantedPath in wanted) {
        final track = byPath[_pathKey(wantedPath)];
        if (track == null) {
          missing++;
        } else {
          ids.add(track.id);
        }
      }
      final playlistId = await _playlists.createPlaylist(name, _now());
      await _playlists.addTracks(playlistId, ids, _now());
      return Result.success(
        M3uImport(
          playlistId: playlistId,
          name: name,
          added: ids.length,
          missing: missing,
        ),
      );
    } on Object catch (e) {
      return _fail(LumeErrorCode.database, path, e);
    }
  }

  /// [path] as import compares it: on Windows, slashes and letter case
  /// folded.
  String _pathKey(String path) =>
      _windows ? p.windows.normalize(path).toLowerCase() : path;

  /// Writes playlist [id] as an .m3u at [path], its songs' paths
  /// relative to that folder, so the file travels with the music. The
  /// path written comes back.
  Future<Result<String, LumeError>> exportM3u(int id, String path) async {
    final Playlist? playlist;
    final List<PlaylistTrack> tracks;
    try {
      playlist = await _playlists.playlistById(id);
      if (playlist == null) return _fail(LumeErrorCode.fileNotFound, '$id');
      tracks = await _playlists.playlistTracks(id);
    } on Object catch (e) {
      return _fail(LumeErrorCode.database, '$id', e);
    }
    final text = writeM3u([
      for (final item in tracks)
        M3uEntry(
          title: item.track.title,
          durationMs: item.track.durationMs,
          path: item.track.path,
        ),
    ], baseDir: p.dirname(p.absolute(path)));
    try {
      await File(path).writeAsString(text);
    } on Object catch (e) {
      return _fail(LumeErrorCode.unknown, path, e);
    }
    return Result.success(path);
  }

  /// Runs [run], turning a database error into a failed [Result].
  Future<Result<T, LumeError>> _dbGuard<T>(Future<T> Function() run) async {
    try {
      return Result.success(await run());
    } on Object catch (e) {
      return _fail(LumeErrorCode.database, 'database', e);
    }
  }
}

Result<T, LumeError> _fail<T>(
  LumeErrorCode code,
  String message, [
  Object? cause,
]) => Result.failure(LumeError(code: code, message: message, cause: cause));

/// The playlists service over the app database.
@Riverpod(keepAlive: true)
PlaylistService playlistService(Ref ref) =>
    PlaylistService(ref.watch(appDatabaseProvider));
