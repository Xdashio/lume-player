import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/video_scanner.dart';
import 'package:path/path.dart' as p;

void main() {
  group('classifyVideo', () {
    test('a season and episode make an episode of the show', () {
      expect(classifyVideo('/v/Harbor.Lights.S01E03.720p.mkv'), (
        kind: 'episode',
        title: 'Harbor Lights',
        year: null,
        season: 1,
        episode: 3,
      ));
    });

    test('an episode with no show in its name takes it from its folders', () {
      final kind = classifyVideo('/v/Long Rains/Season 2/Long.S02E01.mkv');
      expect(kind.kind, 'episode');
      expect(kind.season, 2);
      expect(kind.episode, 1);

      final bare = classifyVideo('/v/Long Rains/Season 2/2x04.mkv');
      expect(bare.title, 'Long Rains');
      expect(bare.season, 2);
      expect(bare.episode, 4);
    });

    test('a year makes a movie', () {
      expect(
        classifyVideo('/v/Captain.America.Civil.War.2016.1080p.BluRay.mkv'),
        (
          kind: 'movie',
          title: 'Captain America Civil War',
          year: 2016,
          season: null,
          episode: null,
        ),
      );
    });

    test('anything else is other', () {
      final kind = classifyVideo('/v/Phone/VID 0412 beach.mp4');
      expect(kind.kind, 'other');
      expect(kind.year, isNull);
    });
  });

  group('scanVideoFoldersSync', () {
    late Directory dir;

    File file(String relative, {int bytes = 10}) =>
        File(p.joinAll([dir.path, ...p.posix.split(relative)]))
          ..createSync(recursive: true)
          ..writeAsBytesSync(List.filled(bytes, 1));

    setUp(() => dir = Directory.systemTemp.createTempSync('lume_vscan_'));
    tearDown(() => dir.deleteSync(recursive: true));

    test('finds videos in subfolders, not hidden ones or other files', () {
      final a = file('Movies/Arrival.2016.mkv');
      final b = file('Shows/Harbor Lights/S01E01.mp4');
      file('Movies/Arrival.2016.srt');
      file('.trash/Old.2001.mkv');
      file('Movies/.Hidden.2002.mkv');

      final scan = scanVideoFoldersSync([(id: 1, path: dir.path)], const {});

      expect(scan.found.map((f) => f.path), unorderedEquals([a.path, b.path]));
      expect(scan.files, 2);
      expect(scan.found.first.folderId, 1);
      expect(scan.found.first.mediaKey, isNotEmpty);
      expect(scan.vanished, isEmpty);
    });

    test('skips unchanged files and lists vanished ones', () {
      final a = file('Arrival.2016.mkv');
      final stat = a.statSync();
      final gone = p.join(dir.path, 'Gone.2010.mkv');

      final scan = scanVideoFoldersSync(
        [(id: 1, path: dir.path)],
        {
          a.path: (
            mtime: stat.modified.millisecondsSinceEpoch,
            size: stat.size,
          ),
          gone: (mtime: 1, size: 1),
        },
      );

      expect(scan.found, isEmpty);
      expect(scan.files, 1);
      expect(scan.vanished, [gone]);
    });

    test('a missing folder keeps its videos', () {
      final elsewhere = p.join(dir.path, 'unplugged', 'Arrival.2016.mkv');
      final scan = scanVideoFoldersSync(
        [(id: 2, path: p.join(dir.path, 'unplugged'))],
        {elsewhere: (mtime: 1, size: 1)},
      );

      expect(scan.missingRoots, [2]);
      expect(scan.vanished, isEmpty);
    });
  });
}
