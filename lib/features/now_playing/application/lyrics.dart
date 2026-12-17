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
}

final songLyricsProvider = AsyncNotifierProvider.autoDispose
    .family<SongLyrics, LyricsResult, Track>(SongLyrics.new);
