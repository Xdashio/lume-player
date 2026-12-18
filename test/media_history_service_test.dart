import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:path/path.dart' as p;

void main() {
  group('resumePoint (docs/04 — Resume logic)', () {
    const duration = Duration(minutes: 10);

    test('resumes past 30s and before 95%', () {
      expect(
        resumePoint(const Duration(seconds: 31), duration),
        const Duration(seconds: 31),
      );
      expect(
        resumePoint(const Duration(minutes: 9), duration),
        const Duration(minutes: 9),
      );
    });

    test('starts over at 30s or less, at 95% or more, or with no duration', () {
      expect(resumePoint(const Duration(seconds: 30), duration), isNull);
      expect(resumePoint(Duration.zero, duration), isNull);
      expect(resumePoint(const Duration(seconds: 570), duration), isNull);
      expect(resumePoint(duration, duration), isNull);
      expect(resumePoint(const Duration(minutes: 5), Duration.zero), isNull);
    });

    test('isCompleted at 95%', () {
      expect(isCompleted(const Duration(seconds: 569), duration), isFalse);
      expect(isCompleted(const Duration(seconds: 570), duration), isTrue);
      expect(isCompleted(const Duration(seconds: 5), Duration.zero), isFalse);
    });
  });

  group('MediaHistoryService', () {
    late AppDatabase db;
    late MediaHistoryService service;
    late Directory dir;

    String video(String name, {int bytes = 10}) {
      final file = File(p.join(dir.path, name))
        ..writeAsBytesSync(List.filled(bytes, 1));
      return file.path;
    }

    setUp(() {
      dir = Directory.systemTemp.createTempSync('lume_history_');
      db = AppDatabase.forTesting();
      // Key by file name, so a moved file keeps its key like a moviehash.
      service = MediaHistoryService(
        db,
        hasher: (path) async => 'key-${p.basename(path)}',
      );
    });

    tearDown(() async {
      await db.close();
      dir.deleteSync(recursive: true);
    });

    test('register adds the video with title, size and played time', () async {
      final path = video('Movie Night.mkv', bytes: 42);
      final before = DateTime.now().subtract(const Duration(seconds: 1));

      final row = (await service.register(path)).valueOrNull!;

      expect(row.mediaKey, 'key-Movie Night.mkv');
      expect(row.path, path);
      expect(row.title, 'Movie Night');
      expect(row.size, 42);
      expect(row.kind, 'video');
      expect(row.lastPositionMs, 0);
      expect(row.completed, isFalse);
      expect(row.lastPlayedAt!.isAfter(before), isTrue);
    });

    test('register keeps the saved position and takes a new path', () async {
      final path = video('a.mkv');
      final key = (await service.register(path)).valueOrNull!.mediaKey;
      await service.savePosition(
        key,
        const Duration(minutes: 3),
        const Duration(minutes: 20),
      );

      final moved = Directory(p.join(dir.path, 'moved'))..createSync();
      final newPath = File(path).renameSync(p.join(moved.path, 'a.mkv')).path;
      final row = (await service.register(newPath)).valueOrNull!;

      expect(row.mediaKey, key);
      expect(row.path, newPath);
      expect(row.lastPositionMs, const Duration(minutes: 3).inMilliseconds);
      expect(row.durationMs, const Duration(minutes: 20).inMilliseconds);
    });

    test('register fails with fileNotFound for a missing file', () async {
      final result = await service.register(p.join(dir.path, 'gone.mkv'));
      expect(result.errorOrNull?.code, LumeErrorCode.fileNotFound);
    });

    test('savePosition marks the video completed at 95%', () async {
      final key = (await service.register(video('a.mkv')))
          .valueOrNull!
          .mediaKey;
      const duration = Duration(minutes: 10);

      await service.savePosition(key, const Duration(minutes: 5), duration);
      var row = (await db.mediaDao.getByKey(key))!;
      expect(row.completed, isFalse);
      expect(row.lastPositionMs, const Duration(minutes: 5).inMilliseconds);

      await service.savePosition(key, const Duration(seconds: 571), duration);
      row = (await db.mediaDao.getByKey(key))!;
      expect(row.completed, isTrue);

      // Watching again from the start is no longer "watched".
      await service.savePosition(key, const Duration(seconds: 10), duration);
      row = (await db.mediaDao.getByKey(key))!;
      expect(row.completed, isFalse);
    });

    test('watchRecent lists played videos newest first', () async {
      await service.register(video('old.mkv'));
      await Future<void>.delayed(const Duration(milliseconds: 1100));
      await service.register(video('new.mkv'));

      final recent = await service.watchRecent().first;
      expect(recent.map((r) => r.title), ['new', 'old']);

      final one = await service.watchRecent(limit: 1).first;
      expect(one.map((r) => r.title), ['new']);
    });

    test('markWatched marks it watched or not, and starts it over', () async {
      final key = (await service.register(video('a.mkv')))
          .valueOrNull!
          .mediaKey;
      await service.savePosition(
        key,
        const Duration(minutes: 3),
        const Duration(minutes: 20),
      );

      await service.markWatched(key, watched: true);
      var row = (await db.mediaDao.getByKey(key))!;
      expect(row.completed, isTrue);
      expect(row.lastPositionMs, 0);

      await service.markWatched(key, watched: false);
      row = (await db.mediaDao.getByKey(key))!;
      expect(row.completed, isFalse);
      expect(row.lastPositionMs, 0);
      expect(row.lastPlayedAt, isNotNull);
    });

    test('markWatched on a library video never played adds its row, '
        'kept off Recent', () async {
      await service.markWatched(
        'lib-key',
        watched: true,
        path: '/videos/Arrival (2016).mkv',
        size: 42,
      );
      final row = (await db.mediaDao.getByKey('lib-key'))!;
      expect(row.completed, isTrue);
      expect(row.path, '/videos/Arrival (2016).mkv');
      expect(row.size, 42);
      expect(row.lastPlayedAt, isNull);

      // Without a path nothing is added.
      await service.markWatched('other-key', watched: true);
      expect(await db.mediaDao.getByKey('other-key'), isNull);
    });

    test(
      'hideFromContinue keeps the position; playing again undoes it',
      () async {
        final path = video('a.mkv');
        final key = (await service.register(path)).valueOrNull!.mediaKey;
        await service.savePosition(
          key,
          const Duration(minutes: 3),
          const Duration(minutes: 20),
        );

        await service.hideFromContinue(key);
        var row = (await db.mediaDao.getByKey(key))!;
        expect(row.continueHidden, isTrue);
        expect(row.lastPositionMs, const Duration(minutes: 3).inMilliseconds);

        await service.register(path);
        row = (await db.mediaDao.getByKey(key))!;
        expect(row.continueHidden, isFalse);
        expect(row.lastPositionMs, const Duration(minutes: 3).inMilliseconds);
      },
    );

    test('removeFromRecent hides the video but keeps its position', () async {
      final key = (await service.register(video('a.mkv')))
          .valueOrNull!
          .mediaKey;
      await service.savePosition(
        key,
        const Duration(minutes: 2),
        const Duration(minutes: 9),
      );

      expect((await service.removeFromRecent(key)).isSuccess, isTrue);

      expect(await service.watchRecent().first, isEmpty);
      final row = (await db.mediaDao.getByKey(key))!;
      expect(row.lastPositionMs, const Duration(minutes: 2).inMilliseconds);
    });
  });
}
