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
  bool missing = false,
  DateTime? at,
}) => RecentVideo(
  mediaKey: title,
  path: '/v/$title.mkv',
  title: title,
  position: Duration(minutes: position),
  duration: Duration(minutes: duration),
  completed: completed,
  missing: missing,
  lastPlayed: at,
);

void main() {
  test('unfinished videos continue, at most twelve; history has all', () {
    final videos = [
      for (var i = 0; i < 13; i++) _v('Film $i', position: 10, duration: 90),
      _v('Show.S01E01', completed: true),
      _v('Gone', position: 10, duration: 90, missing: true),
      _v('Heat'),
    ];
    final groups = groupRecent(videos);
    expect(groups.continueWatching, hasLength(continueWatchingMax));
    expect(groups.continueWatching.first.title, 'Film 0');
    expect(groups.history, videos);
  });

  test('History filters by state and searches the clean title', () {
    final videos = [
      _v('Arrival.2016.1080p', position: 10, duration: 90),
      _v('Heat.1995', duration: 170, completed: true),
      _v('Brand new'),
    ];
    List<String> titles(HistoryFilter f, [String q = '']) => [
      for (final v in filterHistory(videos, filter: f, query: q)) v.title,
    ];
    expect(titles(HistoryFilter.all), hasLength(3));
    expect(titles(HistoryFilter.inProgress), ['Arrival.2016.1080p']);
    expect(titles(HistoryFilter.watched), ['Heat.1995']);
    expect(titles(HistoryFilter.all, 'arr'), ['Arrival.2016.1080p']);
    expect(titles(HistoryFilter.all, 'brand  NEW'), ['Brand new']);
    expect(titles(HistoryFilter.watched, 'arrival'), isEmpty);
  });

  test('History groups by day: today, yesterday, this week, older', () {
    final now = DateTime(2026, 12, 18, 0, 40);
    final groups = groupByDay([
      _v('a', at: DateTime(2026, 12, 18, 0, 12)),
      _v('b', at: DateTime(2026, 12, 17, 21)),
      _v('c', at: DateTime(2026, 12, 17, 19)),
      _v('d', at: DateTime(2026, 12, 14, 22)),
      _v('e', at: DateTime(2026, 12, 6)),
      _v('f'),
    ], now);
    expect([for (final (day, _) in groups) day], HistoryDay.values);
    expect([for (final v in groups[1].$2) v.title], ['b', 'c']);
    expect([for (final v in groups[3].$2) v.title], ['e', 'f']);
    expect(
      groupByDay([_v('x', at: DateTime(2026, 12, 6))], now).single.$1,
      HistoryDay.older,
    );
  });

  test('time left and length read in minutes, then hours', () {
    final l10n = AppLocalizationsEn();
    expect(timeLeft(l10n, _v('a', position: 48, duration: 90)), '42 min left');
    expect(
      timeLeft(l10n, _v('b', position: 10, duration: 135)),
      '2 h 5 min left',
    );
    expect(timeLeft(l10n, _v('c', position: 10)), isNull);
    expect(videoLength(l10n, const Duration(minutes: 124)), '2 h 4 min');
    expect(videoLength(l10n, const Duration(minutes: 42)), '42 min');
    expect(videoLength(l10n, Duration.zero), isNull);
    expect(recentCaption(l10n, _v('d', completed: true)), '');
    expect(recentChip(l10n, _v('e')), isNull);
    expect(
      recentChip(l10n, _v('f', position: 48, duration: 90)),
      '42 min left',
    );
  });
}
