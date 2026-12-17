import 'package:lume/features/home/application/recent_controller.dart';

/// Most unfinished videos Continue watching holds (V-03). The row shows
/// as many as fit the window, all the same size.
const continueWatchingMax = 12;

/// Recent split for the page: unfinished videos to continue, newest
/// first, and the whole history (V-04), which lists them too.
({List<RecentVideo> continueWatching, List<RecentVideo> history}) groupRecent(
  List<RecentVideo> videos,
) => (
  continueWatching: [
    for (final v in videos)
      if (inContinueWatching(v)) v,
  ].take(continueWatchingMax).toList(),
  history: videos,
);

/// Whether [video] belongs under Continue watching: started, not
/// finished, still where it was, and not taken off by hand.
bool inContinueWatching(RecentVideo video) =>
    !video.missing &&
    !video.completed &&
    !video.continueHidden &&
    video.resumeAt != null;

/// The History filter chips (V-04).
enum HistoryFilter {
  /// Every video played.
  all,

  /// Started and not finished.
  inProgress,

  /// Watched to the end.
  watched,
}

/// [videos] that pass [filter] and whose title holds [query] (case and
/// release tags ignored).
List<RecentVideo> filterHistory(
  List<RecentVideo> videos, {
  HistoryFilter filter = HistoryFilter.all,
  String query = '',
}) {
  final words = query.toLowerCase().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  bool matches(RecentVideo v) {
    if (words.isEmpty) return true;
    final text = '${v.displayTitle} ${v.title}'.toLowerCase();
    return words.every(text.contains);
  }

  bool passes(RecentVideo v) => switch (filter) {
    HistoryFilter.all => true,
    HistoryFilter.inProgress => !v.completed && v.position > Duration.zero,
    HistoryFilter.watched => v.completed,
  };
  return [
    for (final v in videos)
      if (passes(v) && matches(v)) v,
  ];
}

/// The day groups History is split into (V-04).
enum HistoryDay {
  /// Played today.
  today,

  /// Played yesterday.
  yesterday,

  /// Played in the last seven days, before yesterday.
  thisWeek,

  /// Played longer ago, or when is not known.
  older,
}

/// Which group a video last played at [when] falls in, seen from [now].
HistoryDay historyDay(DateTime? when, DateTime now) {
  if (when == null) return HistoryDay.older;
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(when.year, when.month, when.day);
  final days = (today.difference(day).inHours / 24).round();
  if (days <= 0) return HistoryDay.today;
  if (days == 1) return HistoryDay.yesterday;
  if (days < 7) return HistoryDay.thisWeek;
  return HistoryDay.older;
}

/// [videos] (newest first) in day groups, each in order, empty groups
/// left out.
List<(HistoryDay, List<RecentVideo>)> groupByDay(
  List<RecentVideo> videos,
  DateTime now,
) {
  final groups = <HistoryDay, List<RecentVideo>>{};
  for (final v in videos) {
    (groups[historyDay(v.lastPlayed, now)] ??= []).add(v);
  }
  return [
    for (final day in HistoryDay.values)
      if (groups[day] case final list?) (day, list),
  ];
}
