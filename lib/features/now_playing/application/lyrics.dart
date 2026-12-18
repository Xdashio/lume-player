import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/data/db/database.dart' show Track;
import 'package:lume/services/lyrics_service.dart';

/// Looks up a song's lyrics; `retry` skips the cache (the Retry button).
typedef LyricsLookup = Future<LyricsResult> Function(Track track, {bool retry});

/// The lookup the lyrics tab uses: [LyricsService.lyricsFor]. Tests swap
/// it for a canned answer.
final lyricsLookupProvider = Provider<LyricsLookup>(
  (ref) => ref.watch(lyricsServiceProvider).lyricsFor,
);

/// Keeps a picked lyrics file as a song's lyrics; null when it can't be
/// read. Tests swap it.
typedef LyricsImport = Future<LyricsResult?> Function(Track track, String path);

/// [LyricsService.importFile] (UX-07).
final lyricsImportProvider = Provider<LyricsImport>(
  (ref) => ref.watch(lyricsServiceProvider).importFile,
);

/// Asks for a lyrics file (`.lrc` or `.txt`); null when the user cancels.
/// Tests swap it.
typedef LyricsFilePick = Future<String?> Function({required String label});

/// The system open dialog, filtered to lyrics files (UX-07).
final lyricsFilePickerProvider = Provider<LyricsFilePick>(
  (ref) =>
      ({required label}) async => (await openFile(
        acceptedTypeGroups: [
          XTypeGroup(label: label, extensions: const ['lrc', 'txt']),
        ],
      ))?.path,
);

/// The lyrics of one song for the Lyrics tab (P7-03). Looked up when the
/// tab first shows the song and dropped once nothing shows it.
class SongLyrics extends AsyncNotifier<LyricsResult> {
  SongLyrics(this.track);

  final Track track;

  @override
  Future<LyricsResult> build() => ref.watch(lyricsLookupProvider)(track);

  /// Asks every source again, LRCLIB included ("No lyrics found" → Retry).
  Future<void> retry() async {
    final lookup = ref.read(lyricsLookupProvider);
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => lookup(track, retry: true));
  }

  /// Shows the words in the file at [path] ("Add lyrics file"). False,
  /// with the lyrics left as they were, when it can't be read.
  Future<bool> addFile(String path) async {
    final found = await ref.read(lyricsImportProvider)(track, path);
    if (found == null) return false;
    state = AsyncData(found);
    return true;
  }
}

final songLyricsProvider = AsyncNotifierProvider.autoDispose
    .family<SongLyrics, LyricsResult, Track>(SongLyrics.new);
