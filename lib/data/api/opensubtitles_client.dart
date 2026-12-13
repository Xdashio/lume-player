import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:lume/core/app_info.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/secure_store.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'opensubtitles_client.g.dart';

/// OpenSubtitles REST v1 (docs/05-INTEGRATIONS.md).
const openSubtitlesBaseUrl = 'https://api.opensubtitles.com/api/v1';

/// Key built in with `--dart-define=OS_API_KEY=…`; empty in local builds.
const builtInOpenSubtitlesKey = String.fromEnvironment('OS_API_KEY');

/// Waits before each retry after a 429 (docs/05: 1s → 2s → 4s).
const openSubtitlesRetryDelays = [
  Duration(seconds: 1),
  Duration(seconds: 2),
  Duration(seconds: 4),
];

/// The signed-in account, from `POST /login`.
class OsAccount {
  const OsAccount({
    required this.username,
    required this.allowedDownloads,
    this.level,
    this.vip = false,
  });

  final String username;

  /// Downloads allowed per day (5 anonymous, 20 free, up to 1000 VIP).
  final int allowedDownloads;
  final String? level;
  final bool vip;
}

/// Download allowance from `GET /infos/user`.
class OsUserInfo {
  const OsUserInfo({
    required this.allowedDownloads,
    required this.remainingDownloads,
    this.downloadsCount = 0,
    this.level,
    this.vip = false,
  });

  /// Reads `data` from `GET /infos/user`.
  factory OsUserInfo.fromJson(Map<String, dynamic> data) {
    final allowed = (data['allowed_downloads'] as num?)?.toInt() ?? 0;
    final used = (data['downloads_count'] as num?)?.toInt() ?? 0;
    final left = (data['remaining_downloads'] as num?)?.toInt();
    return OsUserInfo(
      allowedDownloads: allowed,
      downloadsCount: used,
      remainingDownloads: (left ?? allowed - used).clamp(0, 1 << 30),
      level: data['level'] as String?,
      vip: data['vip'] == true,
    );
  }

  /// Downloads allowed per day.
  final int allowedDownloads;

  /// Downloads used in the last 24 hours.
  final int downloadsCount;

  /// Downloads left today.
  final int remainingDownloads;
  final String? level;
  final bool vip;
}

/// Where the API key requests use comes from.
enum OsKeySource {
  /// The user's own key (Settings → Accounts → Advanced).
  own,

  /// The key built into the app.
  builtIn,

  /// No key: online subtitles can't work.
  none,
}

/// One subtitle file in a search result.
class OsSubtitle {
  const OsSubtitle({
    required this.id,
    required this.fileId,
    required this.fileName,
    required this.language,
    this.release = '',
    this.downloadCount = 0,
    this.hashMatch = false,
    this.hearingImpaired = false,
    this.machineTranslated = false,
    this.title,
    this.year,
  });

  /// Reads one entry of `data` from `GET /subtitles`, or null when it has
  /// no file to download.
  static OsSubtitle? fromJson(Map<String, dynamic> json) {
    final attrs = json['attributes'];
    if (attrs is! Map<String, dynamic>) return null;
    final files = attrs['files'];
    if (files is! List || files.isEmpty) return null;
    final file = files.first;
    if (file is! Map<String, dynamic>) return null;
    final fileId = (file['file_id'] as num?)?.toInt();
    if (fileId == null) return null;
    final feature = attrs['feature_details'];
    final details = feature is Map<String, dynamic>
        ? feature
        : const <String, dynamic>{};
    return OsSubtitle(
      id: '${json['id'] ?? attrs['subtitle_id'] ?? fileId}',
      fileId: fileId,
      fileName: file['file_name'] as String? ?? '',
      language: attrs['language'] as String? ?? '',
      release: attrs['release'] as String? ?? '',
      downloadCount: (attrs['download_count'] as num?)?.toInt() ?? 0,
      hashMatch: attrs['moviehash_match'] == true,
      hearingImpaired: attrs['hearing_impaired'] == true,
      machineTranslated:
          attrs['machine_translated'] == true || attrs['ai_translated'] == true,
      title: details['title'] as String?,
      year: (details['year'] as num?)?.toInt(),
    );
  }

  final String id;
  final int fileId;
  final String fileName;

  /// OpenSubtitles language code, e.g. `en`, `pt-BR`.
  final String language;
  final String release;
  final int downloadCount;

  /// True when the file's moviehash matched (an exact file match).
  final bool hashMatch;
  final bool hearingImpaired;
  final bool machineTranslated;
  final String? title;
  final int? year;
}

/// One page of `GET /subtitles`.
class OsSearchPage {
  const OsSearchPage({
    required this.results,
    this.totalCount = 0,
    this.page = 1,
    this.totalPages = 1,
  });

  final List<OsSubtitle> results;
  final int totalCount;
  final int page;
  final int totalPages;
}

/// A download link from `POST /download`.
class OsDownload {
  const OsDownload({
    required this.link,
    required this.fileName,
    required this.remaining,
    this.resetTimeUtc,
  });

  /// Temporary link to the file; fetch it with [OpenSubtitlesClient.fetch].
  final Uri link;
  final String fileName;

  /// Downloads left today.
  final int remaining;
  final DateTime? resetTimeUtc;
}

/// Sent as [LumeError.cause] with [LumeErrorCode.quotaExceeded].
class OsQuota {
  const OsQuota({this.remaining = 0, this.resetTimeUtc});

  final int remaining;
  final DateTime? resetTimeUtc;
}

/// Client for the OpenSubtitles REST API.
///
/// The API key is the user's own key from secure storage, else the key
/// built into the app. Token and password live only in [SecureStore], and
/// nothing here logs requests or puts headers into errors.
class OpenSubtitlesClient {
  OpenSubtitlesClient({
    required Dio dio,
    required this._store,
    Dio? files,
    String builtInKey = builtInOpenSubtitlesKey,
    this._sleep = _delay,
  }) : _dio = dio,
       _files = files ?? dio,
       _builtInKey = builtInKey.trim();

  final Dio _dio;
  final Dio _files;
  final SecureStore _store;
  final String _builtInKey;
  final Future<void> Function(Duration) _sleep;

  static Future<void> _delay(Duration d) => Future<void>.delayed(d);

  /// The key requests use, or null when there is none.
  Future<String?> apiKey() async {
    final own = (await _store.read(SecureKeys.osApiKey))?.trim();
    if (own != null && own.isNotEmpty) return own;
    return _builtInKey.isEmpty ? null : _builtInKey;
  }

  /// Whether a login token is stored.
  Future<bool> isSignedIn() async =>
      (await _store.read(SecureKeys.osToken)) != null;

  /// Signs in and keeps the token, the password and the account's API
  /// host for later calls.
  Future<Result<OsAccount, LumeError>> login(
    String username,
    String password,
  ) async {
    final result = await _send(
      'POST',
      '/login',
      data: {'username': username, 'password': password},
      withToken: false,
      isLogin: true,
    );
    switch (result) {
      case Failure(:final error):
        return Result.failure(error);
      case Success(:final value):
        final token = value['token'];
        if (token is! String || token.isEmpty) {
          return Result.failure(_unexpected('login gave no token'));
        }
        final host = _apiHost(value['base_url']);
        try {
          await _store.write(SecureKeys.osToken, token);
          await _store.write(SecureKeys.osUsername, username);
          await _store.write(SecureKeys.osPassword, password);
          if (host != null) {
            await _store.write(SecureKeys.osBaseUrl, 'https://$host/api/v1');
          } else {
            await _store.delete(SecureKeys.osBaseUrl);
          }
        } on Exception {
          // No keychain (e.g. no Secret Service on Linux): don't half-save.
          await _clearSession(keepUsername: false);
          return const Result.failure(
            LumeError(
              code: LumeErrorCode.unknown,
              message: "Couldn't save your sign-in on this computer.",
              cause: KeychainUnavailable(),
            ),
          );
        }
        final user = value['user'];
        final u = user is Map<String, dynamic>
            ? user
            : const <String, dynamic>{};
        return Result.success(
          OsAccount(
            username: username,
            allowedDownloads: (u['allowed_downloads'] as num?)?.toInt() ?? 0,
            level: u['level'] as String?,
            vip: u['vip'] == true,
          ),
        );
    }
  }

  /// Signs out. The stored session is removed even when the server can't
  /// be reached.
  Future<Result<void, LumeError>> logout() async {
    if (await isSignedIn()) {
      await _send('DELETE', '/logout', renewToken: false);
    }
    await _clearSession(keepUsername: false);
    return const Result.success(null);
  }

  /// The username of the stored sign-in. Kept after the server refused
  /// the token so the user can sign in again.
  Future<String?> storedUsername() => _store.read(SecureKeys.osUsername);

  /// Account details and today's downloads. Needs a sign-in.
  Future<Result<OsUserInfo, LumeError>> userInfo() async {
    if (!await isSignedIn()) {
      return const Result.failure(
        LumeError(code: LumeErrorCode.unauthorized, message: 'Not signed in.'),
      );
    }
    final result = await _send('GET', '/infos/user');
    switch (result) {
      case Failure(:final error):
        return Result.failure(error);
      case Success(:final value):
        final data = value['data'];
        if (data is! Map<String, dynamic>) {
          return Result.failure(_unexpected('user info gave no data'));
        }
        return Result.success(OsUserInfo.fromJson(data));
    }
  }

  /// The user's own API key, or null when they haven't added one.
  Future<String?> ownApiKey() async {
    final own = (await _store.read(SecureKeys.osApiKey))?.trim();
    return own == null || own.isEmpty ? null : own;
  }

  /// Where [apiKey] comes from.
  Future<OsKeySource> keySource() async {
    if (await ownApiKey() != null) return OsKeySource.own;
    return _builtInKey.isEmpty ? OsKeySource.none : OsKeySource.builtIn;
  }

  /// Keeps [key] as the user's own API key. A blank key removes it.
  Future<Result<void, LumeError>> setOwnApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) return removeOwnApiKey();
    if (!RegExp(r'^[A-Za-z0-9_-]{8,128}$').hasMatch(trimmed)) {
      return const Result.failure(
        LumeError(
          code: LumeErrorCode.invalidSetting,
          message: "That doesn't look like an OpenSubtitles API key.",
        ),
      );
    }
    try {
      await _store.write(SecureKeys.osApiKey, trimmed);
    } on Exception {
      return const Result.failure(
        LumeError(
          code: LumeErrorCode.unknown,
          message: "Couldn't save the key on this computer.",
          cause: KeychainUnavailable(),
        ),
      );
    }
    return const Result.success(null);
  }

  /// Goes back to the key built into the app.
  Future<Result<void, LumeError>> removeOwnApiKey() async {
    try {
      await _store.delete(SecureKeys.osApiKey);
    } on Exception {
      // Nothing stored, or no keychain to remove it from.
    }
    return const Result.success(null);
  }

  /// Searches by OpenSubtitles moviehash: an exact match for the file.
  Future<Result<OsSearchPage, LumeError>> searchByHash(
    String moviehash, {
    List<String> languages = const [],
    int? page,
  }) => _search({
    'moviehash': moviehash.toLowerCase(),
    'languages': _languages(languages),
    'page': page,
  });

  /// Searches by title, used when the hash finds nothing.
  Future<Result<OsSearchPage, LumeError>> searchByQuery(
    String query, {
    int? year,
    int? season,
    int? episode,
    List<String> languages = const [],
    int? page,
  }) => _search({
    'query': query.trim().toLowerCase(),
    'year': year,
    'season_number': season,
    'episode_number': episode,
    'languages': _languages(languages),
    'page': page,
  });

  /// Asks for a download link; each call uses one of today's downloads.
  Future<Result<OsDownload, LumeError>> download(int fileId) async {
    final result = await _send('POST', '/download', data: {'file_id': fileId});
    switch (result) {
      case Failure(:final error):
        return Result.failure(error);
      case Success(:final value):
        final link = Uri.tryParse(value['link'] as String? ?? '');
        if (link == null || link.scheme != 'https' || link.host.isEmpty) {
          return Result.failure(_unexpected('download gave no https link'));
        }
        return Result.success(
          OsDownload(
            link: link,
            fileName: value['file_name'] as String? ?? '$fileId.srt',
            remaining: (value['remaining'] as num?)?.toInt() ?? 0,
            resetTimeUtc: _time(value['reset_time_utc']),
          ),
        );
    }
  }

  /// Fetches the file behind a [download] link. The link is on another
  /// host, so no API key or token is sent with it.
  Future<Result<Uint8List, LumeError>> fetch(Uri link) async {
    if (link.scheme != 'https') {
      return Result.failure(_unexpected('link is not https'));
    }
    try {
      final r = await _files.getUri<List<int>>(
        link,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'User-Agent': lumeUserAgent},
          validateStatus: (_) => true,
        ),
      );
      final status = r.statusCode ?? 0;
      if (status == 429) return Result.failure(_rateLimited());
      if (status < 200 || status >= 300 || r.data == null) {
        return Result.failure(_httpError(status));
      }
      return Result.success(Uint8List.fromList(r.data!));
    } on DioException catch (e) {
      return Result.failure(_dioError(e));
    }
  }

  Future<Result<OsSearchPage, LumeError>> _search(
    Map<String, Object?> params,
  ) async {
    // OpenSubtitles asks for parameters in alphabetical order, without
    // empty values, so identical searches share its cache.
    final keys = params.keys.toList()..sort();
    final query = <String, Object>{
      for (final k in keys)
        if (params[k] != null && '${params[k]}'.isNotEmpty) k: params[k]!,
    };
    final result = await _send('GET', '/subtitles', query: query);
    switch (result) {
      case Failure(:final error):
        return Result.failure(error);
      case Success(:final value):
        final data = value['data'];
        final list = <OsSubtitle>[
          if (data is List)
            for (final item in data)
              if (item is Map<String, dynamic>) ?OsSubtitle.fromJson(item),
        ];
        return Result.success(
          OsSearchPage(
            results: list,
            totalCount: (value['total_count'] as num?)?.toInt() ?? list.length,
            page: (value['page'] as num?)?.toInt() ?? 1,
            totalPages: (value['total_pages'] as num?)?.toInt() ?? 1,
          ),
        );
    }
  }

  Future<Result<Map<String, dynamic>, LumeError>> _send(
    String method,
    String path, {
    Map<String, Object>? query,
    Map<String, Object>? data,
    bool withToken = true,
    bool renewToken = true,
    bool isLogin = false,
  }) async {
    final key = await apiKey();
    if (key == null) {
      return const Result.failure(
        LumeError(
          code: LumeErrorCode.missingApiKey,
          message: 'Add an OpenSubtitles API key in Settings.',
        ),
      );
    }
    var renewed = !renewToken;
    var tries = 0;
    while (true) {
      final base =
          await _store.read(SecureKeys.osBaseUrl) ?? openSubtitlesBaseUrl;
      final token = withToken ? await _store.read(SecureKeys.osToken) : null;
      final Response<Object?> r;
      try {
        r = await _dio.request<Object?>(
          '$base$path',
          queryParameters: query,
          data: data,
          options: Options(
            method: method,
            headers: {
              'Api-Key': key,
              'User-Agent': lumeUserAgent,
              'Accept': 'application/json',
              'Content-Type': ?(data == null ? null : 'application/json'),
              'Authorization': ?(token == null ? null : 'Bearer $token'),
            },
            responseType: ResponseType.json,
            validateStatus: (_) => true,
          ),
        );
      } on DioException catch (e) {
        return Result.failure(_dioError(e));
      }
      final status = r.statusCode ?? 0;
      final body = r.data is Map<String, dynamic>
          ? r.data! as Map<String, dynamic>
          : const <String, dynamic>{};
      if (status >= 200 && status < 300) return Result.success(body);
      if (status == 429) {
        if (tries < openSubtitlesRetryDelays.length) {
          await _sleep(openSubtitlesRetryDelays[tries++]);
          continue;
        }
        return Result.failure(_rateLimited());
      }
      if (_isQuota(status, body)) return Result.failure(_quota(body));
      if (status == 401 || status == 403) {
        if (isLogin) {
          return const Result.failure(
            LumeError(
              code: LumeErrorCode.unauthorized,
              message: 'Wrong username or password.',
            ),
          );
        }
        if (token != null && !renewed) {
          renewed = true;
          if (await _renewToken()) continue;
        }
        if (token != null) await _clearSession(keepUsername: true);
        return const Result.failure(
          LumeError(
            code: LumeErrorCode.unauthorized,
            message: 'Sign in again.',
          ),
        );
      }
      return Result.failure(_httpError(status));
    }
  }

  /// Signs in again with the stored password after the token expired.
  Future<bool> _renewToken() async {
    final user = await _store.read(SecureKeys.osUsername);
    final pass = await _store.read(SecureKeys.osPassword);
    if (user == null || pass == null) return false;
    return (await login(user, pass)).isSuccess;
  }

  Future<void> _clearSession({required bool keepUsername}) async {
    final keys = [
      SecureKeys.osToken,
      SecureKeys.osPassword,
      SecureKeys.osBaseUrl,
      if (!keepUsername) SecureKeys.osUsername,
    ];
    for (final key in keys) {
      try {
        await _store.delete(key);
      } on Exception {
        // Nothing stored, or no keychain to remove it from.
      }
    }
  }

  static String? _languages(List<String> languages) {
    final codes = {
      for (final l in languages)
        if (l.trim().isNotEmpty) l.trim().toLowerCase(),
    }.toList()..sort();
    return codes.isEmpty ? null : codes.join(',');
  }

  /// The host login returned, only when it is an OpenSubtitles host.
  static String? _apiHost(Object? value) {
    if (value is! String) return null;
    final host = value.trim().toLowerCase();
    final ok = RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)*$').hasMatch(host);
    if (!ok) return null;
    if (host == 'opensubtitles.com' || host.endsWith('.opensubtitles.com')) {
      return host;
    }
    return null;
  }

  static bool _isQuota(int status, Map<String, dynamic> body) {
    if (status == 406) return true;
    if (status != 403) return false;
    final message = '${body['message'] ?? ''}'.toLowerCase();
    return message.contains('quota') ||
        message.contains('allowed') ||
        message.contains('download limit') ||
        message.contains('downloaded your');
  }

  static LumeError _quota(Map<String, dynamic> body) {
    final reset = _time(body['reset_time_utc']);
    return LumeError(
      code: LumeErrorCode.quotaExceeded,
      message: 'Download limit reached. Sign in for more.',
      cause: OsQuota(
        remaining: (body['remaining'] as num?)?.toInt() ?? 0,
        resetTimeUtc: reset,
      ),
    );
  }

  static LumeError _rateLimited() => const LumeError(
    code: LumeErrorCode.rateLimited,
    message: 'OpenSubtitles is busy. Try again in a moment.',
  );

  static LumeError _httpError(int status) => LumeError(
    code: LumeErrorCode.unknown,
    message: 'OpenSubtitles error $status.',
    cause: status,
  );

  static LumeError _unexpected(String what) => LumeError(
    code: LumeErrorCode.unknown,
    message: 'Unexpected OpenSubtitles reply: $what.',
  );

  /// Maps a transport failure. Only the failure type goes into the error,
  /// never the request with its headers.
  static LumeError _dioError(DioException e) => switch (e.type) {
    DioExceptionType.cancel => const LumeError(
      code: LumeErrorCode.unknown,
      message: 'Cancelled.',
      cause: 'cancel',
    ),
    _ => LumeError(
      code: LumeErrorCode.network,
      message: "You're offline.",
      cause: e.type.name,
    ),
  };

  static DateTime? _time(Object? value) =>
      value is String ? DateTime.tryParse(value)?.toUtc() : null;
}

/// The app's OpenSubtitles client.
@Riverpod(keepAlive: true)
OpenSubtitlesClient openSubtitlesClient(Ref ref) {
  final options = BaseOptions(
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 30),
  );
  return OpenSubtitlesClient(
    dio: Dio(options),
    files: Dio(options),
    store: ref.watch(secureStoreProvider),
  );
}
