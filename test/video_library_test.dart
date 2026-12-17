import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/video_library.dart';
import 'package:lume/services/video_scanner.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  late AppDatabase db;
  late VideoLibraryService service;

  File file(String relative) => File(p.join(dir.path, relative))
    ..createSync(recursive: true)
    ..writeAsStringSync(relative);

  setUp(() {
    dir = Directory.systemTemp.createTempSync('lume_vlib_');
    db = AppDatabase.forTesting();
    service = VideoLibraryService(
      db,
      scanner: (roots, known) async => scanVideoFoldersSync(roots, known),
    );
  });

  tearDown(() async {
    await service.dispose();
    await db.close();
    dir.deleteSync(recursive: true);
  });

  Future<List<VideoItem>> items() =>
      db.select(db.videoItems).get().then((rows) => rows..sortBy());

  test('adding a folder scans it and sorts its videos by kind', () async {
    file('Arrival.2016.1080p.mkv');
    file('Harbor Lights/Harbor.Lights.S01E02.mkv');
    file('Phone/beach.mp4');

    await service.addFolder(dir.path);
    await service.scanAll();

    final rows = await items();
    expect(
      rows.map((r) => (r.kind, r.title, r.season, r.episode)),
      unorderedEquals([
        ('movie', 'Arrival', null, null),
        ('episode', 'Harbor Lights', 1, 2),
        ('other', 'beach', null, null),
      ]),
    );
    expect(await service.folders(), hasLength(1));
  });

  test('a played video joins up with its history by media key', () async {
    final arrival = file('Arrival.2016.mkv');
    final history = MediaHistoryService(db);
    final key = (await history.register(arrival.path)).valueOrNull!.mediaKey;
    await history.savePosition(
      key,
      const Duration(minutes: 30),
      const Duration(hours: 2),
    );

    await service.addFolder(dir.path);
    await service.scanAll();

    final library = await db.videoDao.watchLibrary().first;
    expect(library, hasLength(1));
    expect(library.single.history?.lastPositionMs, 30 * 60 * 1000);
  });

  test(
    'a rescan drops deleted files and keeps when a video was added',
    () async {
      final keep = file('Arrival.2016.mkv');
      final gone = file('Heat.1995.mkv');
      await service.addFolder(dir.path);
      await service.scanAll();
      final added = (await items())
          .firstWhere((r) => r.path == keep.path)
          .addedAt;

      gone.deleteSync();
      keep.writeAsStringSync('changed and longer');
      final summary = await service.scanAll();

      expect(summary.removed, 1);
      expect(summary.updated, 1);
      final rows = await items();
      expect(rows.map((r) => r.path), [keep.path]);
      expect(rows.single.addedAt, added);
    },
  );

  test('removing a folder takes its videos out of the library', () async {
    file('Arrival.2016.mkv');
    final folder = await service.addFolder(dir.path);
    await service.scanAll();

    await service.removeFolder(folder.id);

    expect(await items(), isEmpty);
    expect(await service.folders(), isEmpty);
  });

  test('adding a folder that is not there fails', () async {
    expect(
      () => service.addFolder(p.join(dir.path, 'nope')),
      throwsA(isA<FileSystemException>()),
    );
  });

  test('a scan asked for during a scan runs once more after it', () async {
    file('Arrival.2016.mkv');
    await service.addFolder(dir.path);
    final first = service.scanAll();
    expect(service.scanning, isTrue);
    final second = service.scanAll();
    expect(identical(first, second), isTrue);
    await first;
    expect(service.scanning, isFalse);
  });
}

extension on List<VideoItem> {
  List<VideoItem> sortBy() => this..sort((a, b) => a.path.compareTo(b.path));
}
