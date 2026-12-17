import 'package:lume/features/home/application/recent_controller.dart';

/// Most unfinished videos Continue watching holds (V-03). The row shows
/// as many as fit the window, all the same size.
const continueWatchingMax = 12;

/// The show an episode belongs to, read from names like
/// "Harbor.Lights.S01E02", "Harbor Lights - 1x02". Null when [title]
/// names no season and episode.
String? seriesName(String title) {
  final match = RegExp(
    r'^(.*?)[\s._-]*(?:[Ss]\d{1,2}[\s._-]*[Ee]\d{1,3}|(?<![A-Za-z0-9])\d{1,2}x\d{2,3}(?![0-9]))',
  ).firstMatch(title);
  if (match == null) return null;
  final show = match
      .group(1)!
      .replaceAll(RegExp('[._]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return show.isEmpty ? null : show;
}

/// One item on Recent below Continue watching: a single video, or the
/// played episodes of one show stacked into a card.
sealed class RecentEntry {
  const RecentEntry();
}

/// A video on its own.
final class RecentSingle extends RecentEntry {
  const RecentSingle(this.video);

  final RecentVideo video;
}

/// Episodes of one show, newest first.
final class RecentSeries extends RecentEntry {
  const RecentSeries({required this.name, required this.episodes});

  final String name;
  final List<RecentVideo> episodes;

  /// Episodes watched to the end.
  int get watched => episodes.where((e) => e.completed).length;

  /// What the card plays: the newest episode not yet finished, or the
  /// newest one when all are.
  RecentVideo get next => episodes.firstWhere(
    (e) => !e.completed && !e.missing,
    orElse: () => episodes.first,
  );
}

/// Recent split for the page: unfinished videos to continue, newest
/// first, then everything else with episodes of a show stacked.
({List<RecentVideo> continueWatching, List<RecentEntry> rest}) groupRecent(
  List<RecentVideo> videos,
) {
  final continueWatching = [
    for (final v in videos)
      if (!v.missing && !v.completed && v.resumeAt != null) v,
  ].take(continueWatchingMax).toList();
  final shown = {for (final v in continueWatching) v.mediaKey};
  final others = [
    for (final v in videos)
      if (!shown.contains(v.mediaKey)) v,
  ];
  final byShow = <String, List<RecentVideo>>{};
  for (final v in others) {
    final show = seriesName(v.title);
    if (show != null) (byShow[show.toLowerCase()] ??= []).add(v);
  }
  final rest = <RecentEntry>[];
  final placed = <String>{};
  for (final v in others) {
    final show = seriesName(v.title);
    final episodes = show == null ? null : byShow[show.toLowerCase()];
    if (show == null || episodes == null || episodes.length < 2) {
      rest.add(RecentSingle(v));
    } else if (placed.add(show.toLowerCase())) {
      rest.add(RecentSeries(name: show, episodes: episodes));
    }
  }
  return (continueWatching: continueWatching, rest: rest);
}
