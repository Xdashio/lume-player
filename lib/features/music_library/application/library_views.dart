import 'dart:async';

import 'package:lume/data/db/daos/library_dao.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/services/library_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:riverpod/riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'library_views.g.dart';

/// What the Songs list can be sorted by (docs/07 — Music).
enum SongSort { title, artist, album, dateAdded, duration }

/// The Songs list order: a field and its direction.
typedef SongOrder = ({SongSort by, bool ascending});

/// The Songs list order. Picking the field already used flips the
/// direction; a new field starts A to Z, short to long, or newest first.
/// Kept while the app runs, like the open tab.
@Riverpod(keepAlive: true)
class SongOrderController extends _$SongOrderController {
  @override
  SongOrder build() => (by: SongSort.title, ascending: true);

  void sortBy(SongSort by) {
    state = state.by == by
        ? (by: by, ascending: !state.ascending)
        : (by: by, ascending: by != SongSort.dateAdded);
  }
}

/// The open Music tab: 0 Songs, 1 Albums, 2 Artists, 3 Playlists. Kept
/// so coming back from an album page shows the same tab.
@Riverpod(keepAlive: true)
class MusicTab extends _$MusicTab {
  @override
  int build() => 0;

  // A method, not a setter, to match the other controllers.
  // ignore: use_setters_to_change_properties
  void select(int index) => state = index;
}

/// [tracks] in [order]. Ties fall back to artist, album and track
/// number, so the list stays stable as a scan adds rows. Date added is
/// the row id: the scan keeps a track's id when it rescans it.
List<Track> sortSongs(List<Track> tracks, SongOrder order) {
  int text(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());
  int byAlbum(Track a, Track b) {
    final album = text(a.album, b.album);
    if (album != 0) return album;
    final disc = (a.discNo ?? 0).compareTo(b.discNo ?? 0);
    if (disc != 0) return disc;
    return (a.trackNo ?? 0).compareTo(b.trackNo ?? 0);
  }

  int fallback(Track a, Track b) {
    final artist = text(a.artist, b.artist);
    if (artist != 0) return artist;
    final album = byAlbum(a, b);
    return album != 0 ? album : a.id.compareTo(b.id);
  }

  int primary(Track a, Track b) => switch (order.by) {
    SongSort.title => text(a.title, b.title),
    SongSort.artist => text(a.artist, b.artist),
    SongSort.album => byAlbum(a, b),
    SongSort.dateAdded => a.id.compareTo(b.id),
    SongSort.duration => a.durationMs.compareTo(b.durationMs),
  };

  final sign = order.ascending ? 1 : -1;
  return [...tracks]..sort((a, b) {
    final first = primary(a, b);
    return first != 0 ? first * sign : fallback(a, b);
  });
}

LibraryDao _dao(Ref ref) => ref.watch(appDatabaseProvider).libraryDao;

// Providers that hand out drift's generated row classes are written by
// hand: riverpod_generator can't see types from database.g.dart.

/// Watched music folders; empty means the first-run screen.
final libraryFolderListProvider =
    StreamProvider.autoDispose<List<LibraryFolder>>(
      (ref) => _dao(ref).watchFolders(),
    );

/// Every song, in the chosen order.
final librarySongsProvider = StreamProvider.autoDispose<List<Track>>((ref) {
  final order = ref.watch(songOrderControllerProvider);
  return _dao(ref).watchTracks().map((tracks) => sortSongs(tracks, order));
});

/// An album's songs in disc and track order.
final albumTracksProvider = StreamProvider.autoDispose.family<List<Track>, int>(
  (ref, id) => _dao(ref).watchAlbumTracks(id),
);

/// An artist's songs, by album then track.
final artistTracksProvider = StreamProvider.autoDispose
    .family<List<Track>, int>((ref, id) => _dao(ref).watchArtistTracks(id));

/// Every album with its song count and length.
@riverpod
Stream<List<AlbumSummary>> libraryAlbums(Ref ref) =>
    _dao(ref).watchAlbumSummaries();

/// Every artist with song and album counts.
@riverpod
Stream<List<ArtistSummary>> libraryArtists(Ref ref) =>
    _dao(ref).watchArtistSummaries();

/// One album, or null once it has left the library.
@riverpod
Stream<AlbumSummary?> albumSummary(Ref ref, int id) => _dao(ref).watchAlbum(id);

/// One artist, or null once they have left the library.
@riverpod
Stream<ArtistSummary?> artistSummary(Ref ref, int id) =>
    _dao(ref).watchArtist(id);

/// An artist's albums.
@riverpod
Stream<List<AlbumSummary>> artistAlbums(Ref ref, int id) =>
    _dao(ref).watchArtistAlbums(id);

/// What happened when the user asked to add a music folder.
enum AddFolderOutcome { added, cancelled, failed }

/// Asks for a folder, then watches and scans it (the library updates as
/// the scan goes).
Future<AddFolderOutcome> addMusicFolder(Ref ref) async {
  // Read both before the dialog: [ref] may be gone once it closes.
  final picker = ref.read(filePickerProvider);
  final library = ref.read(libraryServiceProvider);
  final String? path;
  try {
    path = await picker.pickFolder();
  } on Object {
    return AddFolderOutcome.failed;
  }
  if (path == null) return AddFolderOutcome.cancelled;
  try {
    await library.addFolder(path);
    return AddFolderOutcome.added;
  } on Object {
    return AddFolderOutcome.failed;
  }
}

/// Library actions the screens call, so widgets need no services.
@riverpod
class LibraryActions extends _$LibraryActions {
  @override
  void build() {}

  Future<AddFolderOutcome> addFolder() => addMusicFolder(ref);

  /// Shows [path] in its folder (track menu → Show in folder).
  Future<bool> showInFolder(String path) =>
      ref.read(fileManagerProvider).reveal(path);

  /// Stops watching folder [id] (Settings → Library); its songs leave the
  /// library and the files stay.
  Future<void> removeFolder(int id) =>
      ref.read(libraryServiceProvider).removeFolder(id);

  /// Scans every folder again (Settings → Library → Rescan).
  Future<void> rescan() async {
    try {
      await ref.read(libraryServiceProvider).scanAll();
    } on Object {
      // The scan reports its own progress; a failed one just stops.
    }
  }
}

/// How long the search box waits after a key press before it searches.
const searchDebounce = Duration(milliseconds: 150);

/// The music search in effect (docs/07 — Search, Ctrl+F). [type] waits
/// [searchDebounce] after the last key press, so typing a word searches
/// once rather than once per letter. Emptying the box takes effect at once.
@riverpod
class MusicSearch extends _$MusicSearch {
  Timer? _timer;

  @override
  String build() {
    ref.onDispose(() => _timer?.cancel());
    return '';
  }

  /// The box now holds [text].
  void type(String text) {
    _timer?.cancel();
    final query = text.trim();
    if (query.isEmpty) {
      state = '';
      return;
    }
    _timer = Timer(searchDebounce, () => state = query);
  }

  /// Back to the tabs.
  void clear() {
    _timer?.cancel();
    state = '';
  }
}

/// What the search in effect found, grouped Songs / Albums / Artists.
final musicSearchResultsProvider = FutureProvider.autoDispose<LibrarySearch>(
  (ref) => _dao(ref).search(ref.watch(musicSearchProvider)),
);
