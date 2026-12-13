import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:lume/services/subtitle_service.dart';
import 'package:path/path.dart' as p;

import 'support/fake_os_client.dart';

void main() {
  late FakeOsClient client;
  late Directory dir;
  late DateTime now;
  late SubtitleService service;

  setUp(() {
    client = FakeOsClient();
    dir = Directory.systemTemp.createTempSync('lume_os_');
    now = DateTime(2026, 12, 12, 10);
    service = SubtitleService(
      client: client,
      subtitlesDir: () async => dir,
      now: () => now,
    );
  });

  tearDown(() => dir.deleteSync(recursive: true));

  group('groupByLanguage', () {
    test('preferred languages first, then by count, then by code', () {
      final groups = groupByLanguage(
        [
          sub(1, 'fr'),
          sub(2, 'es'),
          sub(3, 'es'),
          sub(4, 'en'),
          sub(5, 'de'),
          sub(6, 'pt-BR'),
        ],
        preferred: ['en', 'pt'],
      );
      expect(groups.map((g) => g.code), ['en', 'pt-BR', 'es', 'de', 'fr']);
    });

    test('exact matches first, then most downloaded', () {
      final [group] = groupByLanguage([
        sub(1, 'en', downloads: 5),
        sub(2, 'en', downloads: 50),
        sub(3, 'en', downloads: 1, hash: true),
      ]);
      expect(group.results.map((r) => r.fileId), [3, 2, 1]);
    });

    test('drops results with no language', () {
      expect(groupByLanguage([sub(1, '')]), isEmpty);
    });
  });

  test('isMovieHash', () {
    expect(isMovieHash('8e245d9679d31e12'), isTrue);
    expect(isMovieHash('8E245D9679D31E12'), isFalse);
    expect(isMovieHash('path:abc'), isFalse);
  });

  group('searchOnline', () {
    const key = '8e245d9679d31e12';
    const path = '/v/The.Office.S02E05.720p.mkv';

    test('uses the hash when it finds results', () async {
      client.byHash = Result.success(OsSearchPage(results: [sub(1, 'en')]));
      final r = await service.searchOnline(mediaKey: key, path: path);
      expect(r.valueOrNull!.byHash, isTrue);
      expect(r.valueOrNull!.results, hasLength(1));
      expect(client.queries, isEmpty);
    });

    test('falls back to the name when the hash finds nothing', () async {
      client.byQuery = Result.success(OsSearchPage(results: [sub(2, 'en')]));
      final r = await service.searchOnline(mediaKey: key, path: path);
      expect(r.valueOrNull!.byHash, isFalse);
      expect(client.hashes, [key]);
      expect(client.queries, ['The Office|null|2|5']);
    });

    test('a path-keyed file searches by name only', () async {
      await service.searchOnline(mediaKey: 'p:1234', path: path);
      expect(client.hashes, isEmpty);
      expect(client.queries, hasLength(1));
    });

    test('a hash error is returned, not hidden by a name search', () async {
      client.byHash = const Result.failure(
        LumeError(code: LumeErrorCode.network, message: 'offline'),
      );
      final r = await service.searchOnline(mediaKey: key, path: path);
      expect(r.errorOrNull!.code, LumeErrorCode.network);
      expect(client.queries, isEmpty);
    });

    test('caches for 24 hours, unless refreshed', () async {
      client.byHash = Result.success(OsSearchPage(results: [sub(1, 'en')]));
      await service.searchOnline(mediaKey: key, path: path);
      now = now.add(const Duration(hours: 23));
      await service.searchOnline(mediaKey: key, path: path);
      expect(client.hashes, hasLength(1));
      await service.searchOnline(mediaKey: key, path: path, refresh: true);
      expect(client.hashes, hasLength(2));
      now = now.add(const Duration(hours: 25));
      await service.searchOnline(mediaKey: key, path: path);
      expect(client.hashes, hasLength(3));
    });

    test('errors are not cached', () async {
      client.byHash = const Result.failure(
        LumeError(code: LumeErrorCode.network, message: 'offline'),
      );
      await service.searchOnline(mediaKey: key, path: path);
      await service.searchOnline(mediaKey: key, path: path);
      expect(client.hashes, hasLength(2));
    });
  });

  test('searchTitle passes year, season and episode', () async {
    await service.searchTitle('Dune', year: 2021);
    await service.searchTitle('dune ', year: 2021);
    expect(client.queries, ['Dune|2021|null|null']);
  });

  group('download', () {
    test('saves <mediaKey>/<file_id>.<lang>.<ext>', () async {
      final r = await service.download(
        sub(77, 'pt-BR', fileName: 'Film.ASS'),
        mediaKey: 'k1',
      );
      final saved = r.valueOrNull!;
      expect(saved.path, p.join(dir.path, 'k1', '77.pt.ass'));
      expect(saved.remaining, 18);
      expect(File(saved.path).readAsStringSync(), contains('Hi'));
    });

    test('reuses a saved file without a download', () async {
      await service.download(sub(77, 'en'), mediaKey: 'k1');
      final again = await service.download(sub(77, 'en'), mediaKey: 'k1');
      expect(client.downloads, [77]);
      expect(again.valueOrNull!.remaining, isNull);
    });

    test('passes a quota error on', () async {
      client.downloadResult = const Result.failure(
        LumeError(code: LumeErrorCode.quotaExceeded, message: 'limit'),
      );
      final r = await service.download(sub(1, 'en'), mediaKey: 'k1');
      expect(r.errorOrNull!.code, LumeErrorCode.quotaExceeded);
      expect(Directory('${dir.path}/k1').existsSync(), isFalse);
    });
  });

  test('savedFileName keeps safe names', () {
    expect(
      SubtitleService.savedFileName(sub(5, 'zh-TW', fileName: 'a.exe')),
      '5.zh.srt',
    );
    expect(
      SubtitleService.savedFileName(sub(5, '../x', fileName: 'a.vtt')),
      '5.und.vtt',
    );
  });
}
