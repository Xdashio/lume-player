import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/data/db/daos/library_dao.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/services/settings_service.dart';
import 'package:path/path.dart' as p;

/// Whether every word of [query] appears in [text], ignoring case. An
/// empty query matches nothing: the palette then shows its start list.
bool paletteMatches(String query, String text) {
  final words = query.toLowerCase().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  if (words.isEmpty) return false;
  final hay = text.toLowerCase();
  return words.every(hay.contains);
}

/// How well [text] fits [query]: 0 when it starts with it, 1 when a word
/// starts with it, 2 otherwise. Lower sorts first.
int paletteRank(String query, String text) {
  final q = query.trim().toLowerCase();
  final t = text.toLowerCase();
  if (t.startsWith(q)) return 0;
  if (t.contains(' $q')) return 1;
  return 2;
}

/// A folder some recent video lives in.
typedef RecentFolder = ({String path, String name, String firstVideo});

/// What the library, Recent and the playlists hold for one search.
class PaletteData {
  const PaletteData({
    required this.videos,
    required this.folders,
    required this.library,
    required this.playlists,
  });

  static const empty = PaletteData(
    videos: [],
    folders: [],
    library: LibrarySearch.empty,
    playlists: [],
  );

  final List<RecentVideo> videos;
  final List<RecentFolder> folders;
  final LibrarySearch library;
  final List<PlaylistSummary> playlists;
}

/// Most results of one kind the palette lists.
const paletteGroupLimit = 5;

/// Searches videos, folders, songs, albums, artists and playlists for
/// one query (docs/07 — Command palette).
final paletteDataProvider = FutureProvider.autoDispose
    .family<PaletteData, String>((ref, query) async {
      final q = query.trim();
      if (q.isEmpty) return PaletteData.empty;
      // Recent and the playlists are streams already open in the app;
      // what they hold now is enough, and the results follow them.
      final recent = ref.watch(recentControllerProvider).value ?? const [];
      final playlists = ref.watch(playlistListProvider).value ?? const [];
      final library = await ref
          .watch(appDatabaseProvider)
          .libraryDao
          .search(
            q,
            songLimit: paletteGroupLimit,
            groupLimit: paletteGroupLimit,
          );

      List<T> best<T>(Iterable<T> all, String Function(T) text) {
        final found = [
          for (final item in all)
            if (paletteMatches(q, text(item))) item,
        ]..sort((a, b) => paletteRank(q, text(a)) - paletteRank(q, text(b)));
        return found.take(paletteGroupLimit).toList();
      }

      final folders = <String, RecentFolder>{};
      for (final video in recent) {
        if (video.path.contains('://')) continue;
        final dir = p.dirname(video.path);
        folders.putIfAbsent(
          dir,
          () => (path: dir, name: p.basename(dir), firstVideo: video.path),
        );
      }
      return PaletteData(
        videos: best(recent, (v) => v.title),
        folders: best(folders.values, (f) => f.name),
        library: library,
        playlists: best(playlists, (pl) => pl.name),
      );
    });

/// The last searches the user chose a result from, newest first, kept
/// as `ui.recentSearches` (docs/03).
class RecentSearches extends AsyncNotifier<List<String>> {
  /// Most searches kept.
  static const limit = 6;

  @override
  Future<List<String>> build() async {
    final raw = await ref
        .watch(appDatabaseProvider)
        .settingsDao
        .getRawValue(SettingKeys.uiRecentSearches);
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final s in decoded)
          if (s is String) s,
      ].take(limit).toList();
    } on FormatException {
      return const [];
    }
  }

  /// Puts [query] first, once.
  Future<void> add(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    final current = state.value ?? await future;
    final next = [
      q,
      ...current.where((s) => s.toLowerCase() != q.toLowerCase()),
    ].take(limit).toList();
    state = AsyncData(next);
    await _save(next);
  }

  /// Forgets them all.
  Future<void> clear() async {
    state = const AsyncData([]);
    await _save(const []);
  }

  Future<void> _save(List<String> searches) => ref
      .read(appDatabaseProvider)
      .settingsDao
      .upsertRaw(SettingKeys.uiRecentSearches, jsonEncode(searches));
}

final recentSearchesProvider =
    AsyncNotifierProvider<RecentSearches, List<String>>(RecentSearches.new);
