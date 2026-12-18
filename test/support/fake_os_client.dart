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

  // Account (Settings → Accounts).
  bool signedIn = false;
  String? username;
  String? ownKey;
  String builtInKey = 'built-in-key';

  /// Error the next login gives; null signs in.
  LumeError? loginError;
  Result<OsUserInfo, LumeError> infoResult = const Result.success(
    OsUserInfo(
      allowedDownloads: 20,
      downloadsCount: 2,
      remainingDownloads: 18,
      level: 'Sub leecher',
    ),
  );

  /// Error the next key save gives; null saves.
  LumeError? keyError;
  final logins = <String>[];
  int logouts = 0;
  int infoCalls = 0;

  @override
  Future<bool> isSignedIn() async => signedIn;

  @override
  Future<String?> storedUsername() async => username;

  @override
  Future<Result<OsAccount, LumeError>> login(
    String username,
    String password,
  ) async {
    logins.add('$username|$password');
    final error = loginError;
    if (error != null) return Result.failure(error);
    signedIn = true;
    this.username = username;
    return Result.success(OsAccount(username: username, allowedDownloads: 20));
  }

  @override
  Future<Result<void, LumeError>> logout() async {
    logouts++;
    signedIn = false;
    username = null;
    return const Result.success(null);
  }

  @override
  Future<Result<OsUserInfo, LumeError>> userInfo() async {
    infoCalls++;
    return infoResult;
  }

  @override
  Future<String?> ownApiKey() async => ownKey;

  @override
  Future<OsKeySource> keySource() async {
    if (ownKey != null) return OsKeySource.own;
    return builtInKey.isEmpty ? OsKeySource.none : OsKeySource.builtIn;
  }

  @override
  Future<Result<void, LumeError>> setOwnApiKey(String key) async {
    final error = keyError;
    if (error != null) return Result.failure(error);
    ownKey = key.trim();
    return const Result.success(null);
  }

  @override
  Future<Result<void, LumeError>> removeOwnApiKey() async {
    ownKey = null;
    return const Result.success(null);
  }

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
/// client (for the account too), a fixed media key and downloads saved
/// under [dir].
List<Override> onlineOverrides(FakeOsClient client, Directory dir) => [
  // The panel's Add key saves through the account (UX-04).
  openSubtitlesClientProvider.overrideWithValue(client),
  subtitleServiceProvider.overrideWithValue(
    SubtitleService(client: client, subtitlesDir: () async => dir),
  ),
  mediaKeyHasherProvider.overrideWithValue((path) async => '8e245d9679d31e12'),
];
