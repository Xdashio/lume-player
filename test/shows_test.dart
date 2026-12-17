import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/videos/application/library_videos.dart';
import 'package:lume/features/videos/application/shows.dart';

var _id = 0;

LibraryVideo ep(
  String show,
  int season,
  int episode, {
  bool done = false,
  Duration position = Duration.zero,
  DateTime? played,
  DateTime? added,
}) {
  final path = '/v/$show/S${season}E$episode.mkv';
  return LibraryVideo(
    item: VideoItem(
      id: _id++,
      path: path,
      folderId: 1,
      mediaKey: path,
      size: 1,
      mtime: 1,
      kind: 'episode',
      title: show,
      season: season,
      episode: episode,
      addedAt: added ?? DateTime(2026),
    ),
    video: RecentVideo(
      mediaKey: path,
      path: path,
      title: 'S${season}E$episode',
      position: position,
      duration: const Duration(minutes: 45),
      completed: done,
      lastPlayed: played,
    ),
  );
}

void main() {
  test('episodes gather into shows, in season and episode order', () {
    final shows = groupShows([
      ep('Long Rains', 2, 1),
      ep('Harbor Lights', 1, 5),
      ep('Long Rains', 1, 2),
      ep('harbor lights', 1, 1),
      ep('Long Rains', 1, 1),
    ]);
    expect(shows.map((s) => s.title), ['Long Rains', 'Harbor Lights']);
    final rains = shows.first;
    expect(rains.seasons, [1, 2]);
    expect(rains.episodes.map((e) => (e.item.season, e.item.episode)), [
      (1, 1),
      (1, 2),
      (2, 1),
    ]);
    expect(shows.last.season(1).map((e) => e.item.episode), [1, 5]);
  });

  test('next up is the unfinished episode, or the one after the last '
      'watched', () {
    final started = groupShows([
      ep('A', 1, 1, done: true, played: DateTime(2026, 11, 30)),
      ep(
        'A',
        1,
        2,
        position: const Duration(minutes: 5),
        played: DateTime(2026, 12, 2),
      ),
      ep('A', 1, 3),
    ]).single;
    expect(started.nextUp!.item.episode, 2);
    expect(started.state, WatchState.inProgress);

    final between = groupShows([
      ep('B', 1, 1, done: true, played: DateTime(2026, 11, 30)),
      ep('B', 1, 2, done: true, played: DateTime(2026, 12, 3)),
      ep('B', 2, 1),
    ]).single;
    expect((between.nextUp!.item.season, between.nextUp!.item.episode), (2, 1));
    expect(between.watchedCount, 2);

    final fresh = groupShows([ep('C', 1, 1), ep('C', 1, 2)]).single;
    expect(fresh.nextUp, isNull);
    expect(fresh.playTarget.item.episode, 1);
    expect(fresh.state, WatchState.notWatched);

    final done = groupShows([
      ep('D', 1, 1, done: true, played: DateTime(2026, 11, 30)),
    ]).single;
    expect(done.nextUp, isNull);
    expect(done.state, WatchState.watched);
  });

  test('shows filter by state and sort by when they were watched', () {
    final a = groupShows([
      ep('Alpha', 1, 1, done: true, played: DateTime(2026, 11, 30)),
    ]).single;
    final b = groupShows([
      ep('Beta', 1, 1, done: true, played: DateTime(2026, 12, 5)),
      ep('Beta', 1, 2),
    ]).single;
    final c = groupShows([ep('Gamma', 1, 1, added: DateTime(2026, 12, 9))])
        .single;
    expect(filterShows([a, b, c], LibraryFilter.watched), [a]);
    expect(filterShows([a, b, c], LibraryFilter.inProgress), [b]);
    expect(filterShows([a, b, c], LibraryFilter.notWatched), [c]);
    expect(sortShows([a, b, c], LibrarySort.recentlyWatched), [b, a, c]);
    expect(sortShows([c, b, a], LibrarySort.title), [a, b, c]);
    expect(sortShows([a, b, c], LibrarySort.recentlyAdded).first, c);
  });

  test('a show is found by title and has an address', () {
    final shows = groupShows([ep('Harbor Lights', 1, 1)]);
    expect(findShow(shows, 'harbor lights'), shows.single);
    expect(findShow(shows, 'Nope'), isNull);
    expect(showPath('Harbor Lights'), '/videos/shows/Harbor%20Lights');
  });
}
