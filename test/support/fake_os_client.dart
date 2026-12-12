import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/subtitle_service.dart';

/// An OpenSubtitles client that answers from fields and counts calls.
class FakeOsClient implements OpenSubtitlesClient {
  Result<OsSearchPage, LumeError> byHash = const Result.success(
    OsSearchPage(results: []),
  );
  Result<OsSearchPage, LumeError> byQuery = const Result.success(
    OsSearchPage(results: []),
  );
  Result<OsDownload, LumeError> downloadResult = Result.success(
    OsDownload(
      link: Uri.parse('https://dl.example/file.srt'),
      fileName: 'file.srt',
      remaining: 18,
    ),
  );
  Result<Uint8List, LumeError> fetchResult = Result.success(
    Uint8List.fromList('1\n00:00:01,000 --> 00:00:02,000\nHi\n'.codeUnits),
  );
  final hashes = <String>[];
  final queries = <String>[];
  final downloads = <int>[];

  @override
  Future<Result<OsSearchPage, LumeError>> searchByHash(
    String moviehash, {
    List<String> languages = const [],
    int? page,
  }) async {
    hashes.add(moviehash);
    return byHash;
  }

  @override
  Future<Result<OsSearchPage, LumeError>> searchByQuery(
    String query, {
    int? year,
    int? season,
    int? episode,
    List<String> languages = const [],
    int? page,
  }) async {
    queries.add('$query|$year|$season|$episode');
    return byQuery;
  }

  @override
  Future<Result<OsDownload, LumeError>> download(int fileId) async {
    downloads.add(fileId);
    return downloadResult;
  }

  @override
  Future<Result<Uint8List, LumeError>> fetch(Uri link) async => fetchResult;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

OsSubtitle sub(
  int fileId,
  String language, {
  int downloads = 0,
  bool hash = false,
  String fileName = 'x.srt',
}) => OsSubtitle(
  id: '$fileId',
  fileId: fileId,
  fileName: fileName,
  language: language,
  downloadCount: downloads,
  hashMatch: hash,
);

/// Overrides that keep the online subtitle search inside the test: a fake
/// client, a fixed media key and downloads saved under [dir].
List<Override> onlineOverrides(FakeOsClient client, Directory dir) => [
  subtitleServiceProvider.overrideWithValue(
    SubtitleService(client: client, subtitlesDir: () async => dir),
  ),
  mediaKeyHasherProvider.overrideWithValue((path) async => '8e245d9679d31e12'),
];
