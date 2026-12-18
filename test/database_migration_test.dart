import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('lume_migrate_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test(
    'a schema 1 database gains continue_hidden and keeps its rows',
    () async {
      final file = File(p.join(dir.path, 'lume.db'));

      // Make today's database, then take it back to schema 1.
      final current = AppDatabase.forFile(file);
      await current.customStatement('SELECT 1');
      await current.close();
      // setup runs before drift reads the version, so it sees schema 1.
      final db = AppDatabase(
        NativeDatabase(
          file,
          setup: (raw) => raw
            ..execute('ALTER TABLE media_files DROP COLUMN continue_hidden')
            ..execute('DROP TABLE video_items')
            ..execute('DROP TABLE video_folders')
            ..execute('ALTER TABLE queue_state DROP COLUMN played_at')
            ..execute(
              'INSERT INTO media_files (media_key, path, size, kind, title) '
              "VALUES ('k', '/a.mkv', 10, 'video', 'a')",
            )
            ..execute('PRAGMA user_version = 1'),
        ),
      );
      addTearDown(db.close);
      final row = await db.mediaDao.getByKey('k');

      expect(row?.path, '/a.mkv');
      expect(row?.continueHidden, isFalse);
      expect(db.schemaVersion, 4);
      expect(await db.videoDao.listFolders(), isEmpty);
      expect(await db.select(db.videoItems).get(), isEmpty);
      final version = await db
          .customSelect('PRAGMA user_version')
          .map((r) => r.read<int>('user_version'))
          .getSingle();
      expect(version, 4);
    },
  );

  test('a schema 3 database gains queue_state.played_at', () async {
    final file = File(p.join(dir.path, 'lume.db'));
    final current = AppDatabase.forFile(file);
    await current.customStatement('SELECT 1');
    await current.close();
    final db = AppDatabase(
      NativeDatabase(
        file,
        setup: (raw) => raw
          ..execute('ALTER TABLE queue_state DROP COLUMN played_at')
          ..execute(
            'INSERT INTO queue_state (id, track_ids) '
            "VALUES (1, '[3, 4]')",
          )
          ..execute('PRAGMA user_version = 3'),
      ),
    );
    addTearDown(db.close);

    final row = await db.select(db.queueState).getSingle();

    expect(row.trackIds, '[3, 4]');
    expect(row.playedAt, isNull);
  });
}
