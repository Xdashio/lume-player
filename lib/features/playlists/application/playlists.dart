import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/playlists/data/playlist_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'playlists.g.dart';

PlaylistDao _dao(Ref ref) => ref.watch(appDatabaseProvider).playlistDao;

/// Every playlist with its song count and length, by name (docs/07 ·
/// Playlists). Re-emits as one is made, renamed or deleted.
final playlistListProvider = StreamProvider.autoDispose<List<PlaylistSummary>>(
  (ref) => _dao(ref).watchPlaylists(),
);

/// One playlist, or null once it's gone.
final playlistProvider = StreamProvider.autoDispose.family<Playlist?, int>(
  (ref, id) => _dao(ref).watchPlaylist(id),
);

/// The songs of the playlist it is given, in order, with their row ids
/// for the drag and the remove button.
final playlistTracksProvider = StreamProvider.autoDispose
    .family<List<PlaylistTrack>, int>(
      (ref, id) => _dao(ref).watchPlaylistTracks(id),
    );

/// What the playlist screens ask for: making, changing and deleting
/// playlists and carrying them in and out as .m3u files. Widgets read
/// this and show a failure as a toast (docs/02 · Errors). Kept alive:
/// its calls span file dialogs, and nothing watches it in between.
@Riverpod(keepAlive: true)
class PlaylistActions extends _$PlaylistActions {
  PlaylistService get _service => ref.read(playlistServiceProvider);

  @override
  void build() {}

  /// Every playlist by name, once: what "Add to playlist ›" offers.
  Future<List<Playlist>> forMenu() async {
    final all = await _dao(ref).listPlaylists();
    return [...all]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  /// A playlist called [name] to put songs in.
  Future<Result<int, LumeError>> create(String name) => _service.create(name);

  /// Renames playlist [id].
  Future<Result<void, LumeError>> rename(int id, String name) =>
      _service.rename(id, name);

  /// Deletes playlist [id]; its songs stay in the library.
  Future<Result<void, LumeError>> delete(int id) => _service.delete(id);

  /// Appends [trackIds] to playlist [id], returning the new rows' ids.
  Future<Result<List<int>, LumeError>> addTracks(int id, List<int> trackIds) =>
      _service.addTracks(id, trackIds);

  /// Takes the rows [itemIds] out of playlist [id] (Undo of [addTracks]).
  Future<Result<void, LumeError>> removeItems(int id, List<int> itemIds) =>
      _service.removeItems(id, itemIds);

  /// Puts removed songs back at their places (Undo of a removal).
  Future<Result<void, LumeError>> restoreItems(
    int id,
    List<(int position, int trackId)> rows,
  ) => _service.restoreItems(id, rows);

  /// Takes the row [itemId] out of playlist [id].
  Future<Result<void, LumeError>> removeTrack(int id, int itemId) =>
      _service.removeTrack(id, itemId);

  /// Puts the rows of playlist [id] in [orderedItemIds]'s order.
  Future<Result<void, LumeError>> reorder(int id, List<int> orderedItemIds) =>
      _service.reorder(id, orderedItemIds);

  /// Asks for an .m3u file and imports it (docs/07 · Playlists). The
  /// value is null when the file dialog was closed.
  Future<Result<M3uImport?, LumeError>> importFile({
    required String label,
  }) async {
    final path = await ref
        .read(filePickerProvider)
        .pickPlaylistFile(label: label);
    if (path == null) return const Result.success(null);
    return _service.importM3u(path);
  }

  /// Asks where to save playlist [id] as an .m3u and writes it there,
  /// its songs' paths relative to that folder. The value is null when
  /// the save dialog was closed.
  Future<Result<String?, LumeError>> exportFile(int id) async {
    final String? name;
    try {
      name = (await _dao(ref).playlistById(id))?.name;
    } on Object catch (e) {
      return Result.failure(
        LumeError(code: LumeErrorCode.database, message: '$id', cause: e),
      );
    }
    if (name == null) {
      return Result.failure(
        LumeError(code: LumeErrorCode.fileNotFound, message: '$id'),
      );
    }
    final path = await ref
        .read(filePickerProvider)
        .savePlaylistFile(suggestedName: suggestedM3uName(name));
    if (path == null) return const Result.success(null);
    return _service.exportM3u(id, withM3uExtension(path));
  }
}

/// The file name an .m3u for the playlist called [name] is suggested
/// as: the name with the characters a file name can't have swapped out,
/// and no second extension.
String suggestedM3uName(String name) {
  final withoutExtension = name.trim().replaceFirst(
    RegExp(r'\.m3u8?$', caseSensitive: false),
    '',
  );
  final safe = withoutExtension.replaceAll(RegExp(r'[/\\:*?"<>|]'), '_');
  return '${safe.isEmpty ? 'Playlist' : safe}.m3u';
}

/// [path] with an .m3u extension on it, unless it already has one (the
/// save dialog doesn't always add it).
String withM3uExtension(String path) =>
    RegExp(r'\.m3u8?$', caseSensitive: false).hasMatch(path)
    ? path
    : '$path.m3u';
