import 'package:lume/features/videos/application/library_videos.dart';

/// One show in the video library: its episodes in order (V-08).
class LibraryShow {
  /// Creates the show [title] from [episodes], already in order.
  const LibraryShow({required this.title, required this.episodes});

  /// The show's name.
  final String title;

  /// Every episode, by season, then episode number.
  final List<LibraryVideo> episodes;

  /// The seasons it has, in order.
  List<int> get seasons =>
      {for (final e in episodes) e.item.season ?? 1}.toList();

  /// [season]'s episodes, in order.
  List<LibraryVideo> season(int season) => [
    for (final e in episodes)
      if ((e.item.season ?? 1) == season) e,
  ];

  /// How many episodes were watched to the end.
  int get watchedCount =>
      episodes.where((e) => e.state == WatchState.watched).length;

  /// Whether it was watched, started or not yet: watched once every
  /// episode is, started once any is.
  WatchState get state {
    if (episodes.isNotEmpty && watchedCount == episodes.length) {
      return WatchState.watched;
    }
    final started = episodes.any((e) => e.state != WatchState.notWatched);
    return started ? WatchState.inProgress : WatchState.notWatched;
  }

  /// When any episode was last played, or null.
  DateTime? get lastPlayed {
    DateTime? last;
    for (final e in episodes) {
      final at = e.video.lastPlayed;
      if (at != null && (last == null || at.isAfter(last))) last = at;
    }
    return last;
  }

  /// When the first of its episodes was found.
  DateTime get addedAt =>
      episodes.map((e) => e.addedAt).reduce((a, b) => a.isBefore(b) ? a : b);

  /// The newest found episode's date, for Added lately.
  DateTime get lastAdded =>
      episodes.map((e) => e.addedAt).reduce((a, b) => a.isAfter(b) ? a : b);

  /// What to watch next, once the show is started: the episode last
  /// played if it is unfinished, else the first episode after it that is
  /// not watched. Null when nothing was played yet or it is all watched.
  LibraryVideo? get nextUp {
    LibraryVideo? last;
    for (final e in episodes) {
      final at = e.video.lastPlayed;
      if (at == null) continue;
      final lastAt = last?.video.lastPlayed;
      if (lastAt == null || at.isAfter(lastAt)) last = e;
    }
    if (last == null) return null;
    if (last.state == WatchState.inProgress) return last;
    final after = episodes.skip(episodes.indexOf(last) + 1);
    for (final e in after) {
      if (e.state != WatchState.watched) return e;
    }
    return null;
  }

  /// What the show's Play button starts: the next episode, else the
  /// first one not watched, else the first.
  LibraryVideo get playTarget =>
      nextUp ??
      episodes.firstWhere(
        (e) => e.state != WatchState.watched,
        orElse: () => episodes.first,
      );

  /// An episode with a saved frame, for the show's card: the latest one
  /// played, or null.
  LibraryVideo? get cover {
    LibraryVideo? best;
    for (final e in episodes) {
      if (e.video.thumbnail == null) continue;
      final at = e.video.lastPlayed;
      final bestAt = best?.video.lastPlayed;
      if (best == null ||
          (at != null && (bestAt == null || at.isAfter(bestAt)))) {
        best = e;
      }
    }
    return best;
  }
}

/// The episodes in [videos] gathered into shows, by title, ignoring
/// case; each show's episodes in season and episode order.
List<LibraryShow> groupShows(Iterable<LibraryVideo> videos) {
  final byKey = <String, List<LibraryVideo>>{};
  final names = <String, String>{};
  for (final v in videos) {
    if (v.item.kind != 'episode') continue;
    final key = v.title.toLowerCase();
    (byKey[key] ??= []).add(v);
    names.putIfAbsent(key, () => v.title);
  }
  int order(LibraryVideo a, LibraryVideo b) {
    final s = (a.item.season ?? 1).compareTo(b.item.season ?? 1);
    if (s != 0) return s;
    final e = (a.item.episode ?? 0).compareTo(b.item.episode ?? 0);
    return e != 0 ? e : a.item.path.compareTo(b.item.path);
  }

  return [
    for (final MapEntry(:key, :value) in byKey.entries)
      LibraryShow(title: names[key]!, episodes: value..sort(order)),
  ];
}

/// The shows that [filter] keeps.
List<LibraryShow> filterShows(
  Iterable<LibraryShow> shows,
  LibraryFilter filter,
) => [
  for (final s in shows)
    if (switch (filter) {
      LibraryFilter.all => true,
      LibraryFilter.notWatched => s.state == WatchState.notWatched,
      LibraryFilter.inProgress => s.state == WatchState.inProgress,
      LibraryFilter.watched => s.state == WatchState.watched,
    })
      s,
];

/// [shows] in the order [sort] asks for; a show has no year, so Year
/// sorts by title.
List<LibraryShow> sortShows(Iterable<LibraryShow> shows, LibrarySort sort) {
  int byTitle(LibraryShow a, LibraryShow b) =>
      a.title.toLowerCase().compareTo(b.title.toLowerCase());
  int newest(DateTime? a, DateTime? b) => switch ((a, b)) {
    (null, null) => 0,
    (null, _) => 1,
    (_, null) => -1,
    (final a?, final b?) => b.compareTo(a),
  };
  int compare(LibraryShow a, LibraryShow b) {
    final first = switch (sort) {
      LibrarySort.title || LibrarySort.year => 0,
      LibrarySort.recentlyWatched => newest(a.lastPlayed, b.lastPlayed),
      LibrarySort.recentlyAdded => newest(a.lastAdded, b.lastAdded),
    };
    return first != 0 ? first : byTitle(a, b);
  }

  return [...shows]..sort(compare);
}

/// The show whose title is [title], ignoring case, or null.
LibraryShow? findShow(Iterable<LibraryShow> shows, String title) {
  final key = title.toLowerCase();
  for (final s in shows) {
    if (s.title.toLowerCase() == key) return s;
  }
  return null;
}

/// The address of [title]'s page.
String showPath(String title) => '/videos/shows/${Uri.encodeComponent(title)}';
