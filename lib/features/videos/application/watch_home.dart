import 'package:lume/features/videos/application/library_videos.dart';
import 'package:lume/features/videos/application/shows.dart';

/// A show's next episode on Watch home (V-09).
class NextEpisode {
  /// Creates the entry for [episode] of [show].
  const NextEpisode({
    required this.show,
    required this.episode,
    required this.newSeason,
  });

  /// The show being watched.
  final LibraryShow show;

  /// The episode to watch next.
  final LibraryVideo episode;

  /// Whether [episode] starts a season after the one last watched.
  final bool newSeason;
}

/// The next episode of each show that was started, newest watched first.
/// A show whose next episode is half watched is left out: it is already
/// under Continue watching.
List<NextEpisode> nextEpisodes(Iterable<LibraryShow> shows) {
  final out = <NextEpisode>[];
  for (final show in shows) {
    final next = show.nextUp;
    if (next == null || next.state == WatchState.inProgress) continue;
    LibraryVideo? last;
    for (final e in show.episodes) {
      final at = e.video.lastPlayed;
      if (at == null) continue;
      final lastAt = last?.video.lastPlayed;
      if (lastAt == null || at.isAfter(lastAt)) last = e;
    }
    if (last == null) continue;
    out.add(
      NextEpisode(
        show: show,
        episode: next,
        newSeason: (next.item.season ?? 1) > (last.item.season ?? 1),
      ),
    );
  }
  out.sort((a, b) {
    final at = a.show.lastPlayed;
    final bt = b.show.lastPlayed;
    if (at == null || bt == null) return 0;
    return bt.compareTo(at);
  });
  return out;
}

/// Videos the folders gained that were never played, newest first. A
/// show that is new counts once, by its first episode; a show already
/// started is left to Next episode.
List<LibraryVideo> addedLately(Iterable<LibraryVideo> videos) {
  final started = {
    for (final v in videos)
      if (v.item.kind == 'episode' && v.video.lastPlayed != null)
        v.title.toLowerCase(),
  };
  final firstEpisode = <String, LibraryVideo>{};
  for (final show in groupShows(videos)) {
    firstEpisode[show.title.toLowerCase()] = show.episodes.first;
  }
  final fresh =
      videos
          .where(
            (v) =>
                v.video.lastPlayed == null &&
                v.state == WatchState.notWatched &&
                !v.video.missing,
          )
          .toList()
        ..sort((a, b) {
          final at = b.addedAt.compareTo(a.addedAt);
          return at != 0 ? at : a.title.compareTo(b.title);
        });
  final seen = <String>{};
  return [
    for (final v in fresh)
      if (v.item.kind != 'episode')
        v
      else if (!started.contains(v.title.toLowerCase()) &&
          seen.add(v.title.toLowerCase()))
        firstEpisode[v.title.toLowerCase()]!,
  ];
}
