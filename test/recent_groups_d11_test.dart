import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/application/recent_groups.dart';
import 'package:lume/features/home/presentation/recent_videos.dart';
import 'package:lume/l10n/generated/app_localizations_en.dart';

RecentVideo _v(
  String title, {
  int position = 0,
  int duration = 0,
  bool completed = false,
}) => RecentVideo(
  mediaKey: title,
  path: '/v/$title.mkv',
  title: title,
  position: Duration(minutes: position),
  duration: Duration(minutes: duration),
  completed: completed,
);

void main() {
  test('series names come from SxxEyy and 1x02 names', () {
    expect(seriesName('Harbor.Lights.S01E02.1080p'), 'Harbor Lights');
    expect(seriesName('Harbor Lights - s1e3'), 'Harbor Lights');
    expect(seriesName('harbor_lights_2x10'), 'harbor lights');
    expect(seriesName('Arrival (2016)'), isNull);
    expect(seriesName('S01E01'), isNull);
  });

  test('unfinished videos continue, at most twelve; the rest stack', () {
    final groups = groupRecent([
      for (var i = 0; i < 13; i++) _v('Film $i', position: 10, duration: 90),
      _v('Show.S01E01', completed: true),
      _v('Heat'),
      _v('Show.S01E02'),
    ]);
    expect(groups.continueWatching, hasLength(continueWatchingMax));
    expect(groups.continueWatching.first.title, 'Film 0');
    final rest = groups.rest;
    expect(rest, hasLength(3));
    expect((rest[0] as RecentSingle).video.title, 'Film 12');
    final show = rest[1] as RecentSeries;
    expect(show.name, 'Show');
    expect(show.episodes, hasLength(2));
    expect(show.watched, 1);
    expect(show.next.title, 'Show.S01E02');
    expect((rest[2] as RecentSingle).video.title, 'Heat');
  });

  test('one episode alone stays a plain card', () {
    final rest = groupRecent([_v('Show.S01E01')]).rest;
    expect(rest.single, isA<RecentSingle>());
  });

  test('time left reads in minutes, then hours', () {
    final l10n = AppLocalizationsEn();
    expect(timeLeft(l10n, _v('a', position: 48, duration: 90)), '42 min left');
    expect(
      timeLeft(l10n, _v('b', position: 10, duration: 135)),
      '2 h 5 min left',
    );
    expect(timeLeft(l10n, _v('c', position: 10)), isNull);
    expect(recentCaption(l10n, _v('d', completed: true)), '');
    expect(recentCaption(l10n, _v('e')), '');
  });
}
