import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/videos/application/library_videos.dart';
import 'package:path/path.dart' as p;

LibraryVideo lv(
  String title, {
  int? year,
  Duration position = Duration.zero,
  bool completed = false,
  DateTime? played,
  DateTime? added,
}) {
  final path = '/v/Movies/$title.mkv';
  return LibraryVideo(
    item: VideoItem(
      id: title.hashCode,
      path: path,
      folderId: 1,
      mediaKey: 'key-$title',
      size: 1,
      mtime: 1,
      kind: 'movie',
      title: title,
      year: year,
      addedAt: added ?? DateTime(2026),
    ),
    video: RecentVideo(
      mediaKey: 'key-$title',
      path: path,
      title: title,
      position: position,
      duration: const Duration(minutes: 100),
      completed: completed,
      lastPlayed: played,
    ),
  );
}

void main() {
  final arrival = lv('Arrival', year: 2016, played: DateTime(2026, 12, 2));
  final columbus = lv(
    'Columbus',
    year: 2017,
    position: const Duration(minutes: 20),
    played: DateTime(2026, 12, 10),
    added: DateTime(2026, 12, 5),
  );
  final paterson = lv('paterson', completed: true, added: DateTime(2026, 6));
  final all = [arrival, columbus, paterson];

  test('the watch state comes from the history', () {
    expect(arrival.state, WatchState.notWatched);
    expect(columbus.state, WatchState.inProgress);
    expect(paterson.state, WatchState.watched);
  });

  test('filters keep only their state', () {
    expect(filterLibrary(all, LibraryFilter.all), all);
    expect(filterLibrary(all, LibraryFilter.notWatched), [arrival]);
    expect(filterLibrary(all, LibraryFilter.inProgress), [columbus]);
    expect(filterLibrary(all, LibraryFilter.watched), [paterson]);
  });

  test('sorts put the unknown last and fall back to the title', () {
    expect(sortLibrary(all, LibrarySort.title), [arrival, columbus, paterson]);
    expect(sortLibrary(all, LibrarySort.recentlyWatched), [
      columbus,
      arrival,
      paterson,
    ]);
    expect(sortLibrary(all, LibrarySort.year), [columbus, arrival, paterson]);
    expect(sortLibrary(all, LibrarySort.recentlyAdded), [
      columbus,
      paterson,
      arrival,
    ]);
  });

  test('commonFolder finds the deepest shared folder', () {
    // Native separators, so the same check holds on Windows.
    final h = p.join(p.separator, 'h');
    expect(
      commonFolder([
        p.join(h, 'Videos', 'Movies', 'a.mkv'),
        p.join(h, 'Videos', 'Movies', 'b', 'c.mkv'),
      ]),
      p.join(h, 'Videos', 'Movies'),
    );
    expect(
      commonFolder([p.join(h, 'Videos', 'a.mkv'), p.join(h, 'Music', 'b.mkv')]),
      h,
    );
    expect(commonFolder(const []), isNull);
  });

  test(
    'shortFolder writes the home folder as ~',
    () {
      expect(shortFolder('/home/ann/Videos', home: '/home/ann'), '~/Videos');
      expect(shortFolder('/media/disk', home: '/home/ann'), '/media/disk');
    },
    // Windows paths are shown as they are (no ~), see shortFolder.
    skip: Platform.isWindows ? 'no ~ on Windows' : false,
  );
}
