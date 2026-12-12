import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/app_info.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:lume/data/secure_store.dart';

/// A reply the fake server gives: a status and JSON body, or a failure.
class _Reply {
  const _Reply(this.status, [this.body = const <String, dynamic>{}])
    : offline = false,
      bytes = null;
  const _Reply.offline()
    : status = 0,
      body = null,
      offline = true,
      bytes = null;
  const _Reply.bytes(this.bytes) : status = 200, body = null, offline = false;

  final int status;
  final Object? body;
  final bool offline;
  final List<int>? bytes;
}

/// Dio adapter that records requests and answers from a queue.
class _FakeServer implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final replies = <_Reply>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final reply = replies.removeAt(0);
    if (reply.offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'no network',
      );
    }
    if (reply.bytes != null) {
      return ResponseBody.fromBytes(reply.bytes!, 200);
    }
    return ResponseBody.fromString(
      jsonEncode(reply.body),
      reply.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// A store whose writes fail, like a Linux desktop without a keychain.
class _BrokenStore extends MemorySecureStore {
  @override
  Future<void> write(String key, String value) =>
      Future.error(Exception('no keychain'));
}

const _searchBody = {
  'total_count': 3,
  'total_pages': 1,
  'page': 1,
  'data': [
    {
      'id': '101',
      'attributes': {
        'language': 'en',
        'download_count': 900,
        'moviehash_match': true,
        'release': 'Bunny.2008.1080p',
        'hearing_impaired': false,
        'feature_details': {'title': 'Big Buck Bunny', 'year': 2008},
        'files': [
          {'file_id': 5001, 'file_name': 'Bunny.2008.1080p.srt'},
        ],
      },
    },
    {
      'id': '102',
      'attributes': {
        'language': 'fr',
        'download_count': 12,
        'files': [
          {'file_id': 5002, 'file_name': 'bunny.fr.srt'},
        ],
      },
    },
    {
      'id': '103',
      'attributes': {'language': 'de', 'files': <Object>[]},
    },
  ],
};

void main() {
  late _FakeServer server;
  late MemorySecureStore store;
  late List<Duration> sleeps;

  OpenSubtitlesClient client({String builtInKey = 'built-in-key'}) {
    final dio = Dio()..httpClientAdapter = server;
    return OpenSubtitlesClient(
      dio: dio,
      store: store,
      builtInKey: builtInKey,
      sleep: (d) async => sleeps.add(d),
    );
  }

  Future<void> signIn(OpenSubtitlesClient c, {String? baseUrl}) async {
    server.replies.add(
      _Reply(200, {
        'token': 'jwt-1',
        'base_url': ?baseUrl,
        'user': {'allowed_downloads': 20, 'level': 'Sub leecher', 'vip': false},
      }),
    );
    expect((await c.login('sam', 'pw-secret')).isSuccess, isTrue);
  }

  setUp(() {
    server = _FakeServer();
    store = MemorySecureStore();
    sleeps = [];
  });

  test('app version matches pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(
      r'^version:\s*([^+\s]+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(appVersion, version);
    expect(lumeUserAgent, 'Lume v$version');
  });

  group('API key and headers', () {
    test('no key at all fails without a request', () async {
      final r = await client(builtInKey: '').searchByHash('abc');
      expect(r.errorOrNull?.code, LumeErrorCode.missingApiKey);
      expect(server.requests, isEmpty);
    });

    test('built-in key, user agent, no token when signed out', () async {
      server.replies.add(const _Reply(200, _searchBody));
      await client().searchByHash('ABCDEF0123456789');
      final h = server.requests.single.headers;
      expect(h['Api-Key'], 'built-in-key');
      expect(h['User-Agent'], 'Lume v1.0.0');
      expect(h.containsKey('Authorization'), isFalse);
      expect(
        server.requests.single.uri.toString(),
        startsWith('$openSubtitlesBaseUrl/subtitles'),
      );
    });

    test("the user's own key overrides the built-in one", () async {
      store.values[SecureKeys.osApiKey] = ' my-key ';
      server.replies.add(const _Reply(200, _searchBody));
      await client().searchByHash('abc');
      expect(server.requests.single.headers['Api-Key'], 'my-key');
    });
  });

  group('login and logout', () {
    test('login keeps the session and uses the returned host', () async {
      final c = client();
      server.replies.add(
        const _Reply(200, {
          'token': 'jwt-1',
          'base_url': 'vip-api.opensubtitles.com',
          'user': {'allowed_downloads': 1000, 'level': 'VIP', 'vip': true},
        }),
      );
      final account = (await c.login('sam', 'pw-secret')).valueOrNull!;
      expect(account.allowedDownloads, 1000);
      expect(account.vip, isTrue);
      expect(account.username, 'sam');
      final login = server.requests.single;
      expect(login.method, 'POST');
      expect(login.data, {'username': 'sam', 'password': 'pw-secret'});
      expect(login.headers.containsKey('Authorization'), isFalse);
      expect(store.values[SecureKeys.osToken], 'jwt-1');
      expect(store.values[SecureKeys.osPassword], 'pw-secret');
      expect(await c.isSignedIn(), isTrue);

      server.replies.add(const _Reply(200, _searchBody));
      await c.searchByHash('abc');
      final search = server.requests.last;
      expect(
        search.uri.toString(),
        startsWith('https://vip-api.opensubtitles.com/api/v1/subtitles'),
      );
      expect(search.headers['Authorization'], 'Bearer jwt-1');
    });

    test('a base_url outside opensubtitles.com is ignored', () async {
      final c = client();
      await signIn(c, baseUrl: 'evil.example.com');
      expect(store.values.containsKey(SecureKeys.osBaseUrl), isFalse);
      server.replies.add(const _Reply(200, _searchBody));
      await c.searchByHash('abc');
      expect(server.requests.last.uri.host, 'api.opensubtitles.com');
    });

    test('wrong password stores nothing', () async {
      server.replies.add(const _Reply(401, {'message': 'Error'}));
      final r = await client().login('sam', 'bad');
      expect(r.errorOrNull?.code, LumeErrorCode.unauthorized);
      expect(r.errorOrNull?.message, 'Wrong username or password.');
      expect(store.values, isEmpty);
    });

    test('no keychain: login fails cleanly and saves nothing', () async {
      store = _BrokenStore();
      server.replies.add(const _Reply(200, {'token': 'jwt-1'}));
      final r = await client().login('sam', 'pw-secret');
      expect(r.errorOrNull?.code, LumeErrorCode.unknown);
      expect(store.values, isEmpty);
    });

    test('logout sends DELETE with the token and clears the session', () async {
      final c = client();
      await signIn(c);
      server.replies.add(
        const _Reply(200, {'message': 'token successfully destroyed'}),
      );
      expect((await c.logout()).isSuccess, isTrue);
      final req = server.requests.last;
      expect(req.method, 'DELETE');
      expect(req.uri.path, '/api/v1/logout');
      expect(req.headers['Authorization'], 'Bearer jwt-1');
      expect(store.values, isEmpty);
    });

    test('logout while offline still signs out here', () async {
      final c = client();
      await signIn(c);
      server.replies.add(const _Reply.offline());
      expect((await c.logout()).isSuccess, isTrue);
      expect(await c.isSignedIn(), isFalse);
    });
  });

  group('account and own key', () {
    test('userInfo reads downloads left with the token', () async {
      final c = client();
      await signIn(c);
      server.replies.add(
        const _Reply(200, {
          'data': {
            'allowed_downloads': 20,
            'downloads_count': 3,
            'remaining_downloads': 17,
            'level': 'Sub leecher',
            'vip': false,
          },
        }),
      );
      final info = (await c.userInfo()).valueOrNull!;
      expect(info.allowedDownloads, 20);
      expect(info.downloadsCount, 3);
      expect(info.remainingDownloads, 17);
      expect(info.level, 'Sub leecher');
      final req = server.requests.last;
      expect(req.method, 'GET');
      expect(req.uri.path, '/api/v1/infos/user');
      expect(req.headers['Authorization'], 'Bearer jwt-1');
    });

    test('userInfo works out downloads left when the server omits it', () {
      final info = OsUserInfo.fromJson(const {
        'allowed_downloads': 20,
        'downloads_count': 25,
      });
      expect(info.remainingDownloads, 0);
    });

    test('userInfo without a sign-in asks nothing', () async {
      final r = await client().userInfo();
      expect(r.errorOrNull?.code, LumeErrorCode.unauthorized);
      expect(server.requests, isEmpty);
    });

    test('a refused token signs out but keeps the username', () async {
      final c = client();
      await signIn(c);
      server.replies.addAll([
        const _Reply(401, {'message': 'expired'}),
        const _Reply(401, {'message': 'Error'}),
      ]);
      final r = await c.userInfo();
      expect(r.errorOrNull?.code, LumeErrorCode.unauthorized);
      expect(await c.isSignedIn(), isFalse);
      expect(await c.storedUsername(), 'sam');
      expect(store.values.containsKey(SecureKeys.osPassword), isFalse);
    });

    test('key source: own, built in or none', () async {
      expect(await client().keySource(), OsKeySource.builtIn);
      expect(await client(builtInKey: '').keySource(), OsKeySource.none);
      final c = client(builtInKey: '');
      expect((await c.setOwnApiKey('  myOwnKey1234  ')).isSuccess, isTrue);
      expect(store.values[SecureKeys.osApiKey], 'myOwnKey1234');
      expect(await c.ownApiKey(), 'myOwnKey1234');
      expect(await c.keySource(), OsKeySource.own);
      expect(await c.apiKey(), 'myOwnKey1234');
      await c.removeOwnApiKey();
      expect(await c.keySource(), OsKeySource.none);
      expect(await c.apiKey(), isNull);
    });

    test('a blank key removes the own key', () async {
      store.values[SecureKeys.osApiKey] = 'myOwnKey1234';
      final c = client();
      expect((await c.setOwnApiKey('   ')).isSuccess, isTrue);
      expect(await c.keySource(), OsKeySource.builtIn);
    });

    test('a key with spaces or odd marks is refused', () async {
      final c = client();
      for (final bad in ['short', 'has space inside', 'key;rm -rf /']) {
        final r = await c.setOwnApiKey(bad);
        expect(r.errorOrNull?.code, LumeErrorCode.invalidSetting, reason: bad);
      }
      expect(store.values, isEmpty);
    });

    test('no keychain: the key is not saved and says why', () async {
      store = _BrokenStore();
      final r = await client().setOwnApiKey('myOwnKey1234');
      expect(r.errorOrNull?.cause, isA<KeychainUnavailable>());
    });
  });

  group('search', () {
    test('by hash: sorted lowercase params, parsed results', () async {
      server.replies.add(const _Reply(200, _searchBody));
      final page = (await client().searchByHash(
        'ABCDEF0123456789',
        languages: ['fr', 'EN', 'en'],
      )).valueOrNull!;
      final req = server.requests.single;
      expect(req.method, 'GET');
      expect(req.uri.query, 'languages=en%2Cfr&moviehash=abcdef0123456789');
      expect(page.totalCount, 3);
      expect(page.results, hasLength(2), reason: 'entry without files skipped');
      final first = page.results.first;
      expect(first.fileId, 5001);
      expect(first.language, 'en');
      expect(first.hashMatch, isTrue);
      expect(first.downloadCount, 900);
      expect(first.title, 'Big Buck Bunny');
      expect(first.year, 2008);
      expect(page.results.last.hashMatch, isFalse);
    });

    test(
      'by query: title, year, season and episode, no empty params',
      () async {
        server.replies.add(const _Reply(200, {'data': <Object>[]}));
        final page = (await client().searchByQuery(
          ' The Office ',
          year: 2005,
          season: 2,
          episode: 3,
        )).valueOrNull!;
        expect(
          server.requests.single.uri.query,
          'episode_number=3&query=the+office&season_number=2&year=2005',
        );
        expect(page.results, isEmpty);
      },
    );
  });

  group('download', () {
    test('gives the link and remaining quota', () async {
      server.replies.add(
        const _Reply(200, {
          'link': 'https://www.opensubtitles.com/download/abc/sub.srt',
          'file_name': 'sub.srt',
          'requests': 3,
          'remaining': 17,
          'reset_time_utc': '2026-12-13T00:00:00.000Z',
        }),
      );
      final d = (await client().download(5001)).valueOrNull!;
      final req = server.requests.single;
      expect(req.method, 'POST');
      expect(req.data, {'file_id': 5001});
      expect(req.headers['Content-Type'], 'application/json');
      expect(d.link.host, 'www.opensubtitles.com');
      expect(d.remaining, 17);
      expect(d.resetTimeUtc, DateTime.utc(2026, 12, 13));
    });

    test('fetch sends no API key or token to the file host', () async {
      final c = client();
      await signIn(c);
      server.replies.add(
        _Reply.bytes(utf8.encode('1\n00:00:01,000 --> 2\nHi')),
      );
      final bytes = (await c.fetch(
        Uri.parse('https://dl.opensubtitles.org/file/1'),
      )).valueOrNull!;
      expect(utf8.decode(bytes), contains('Hi'));
      final h = server.requests.last.headers;
      expect(h.containsKey('Api-Key'), isFalse);
      expect(h.containsKey('Authorization'), isFalse);
      expect(h['User-Agent'], lumeUserAgent);
    });

    test('fetch refuses a link that is not https', () async {
      final r = await client().fetch(Uri.parse('http://x.test/a.srt'));
      expect(r.isFailure, isTrue);
      expect(server.requests, isEmpty);
    });
  });

  // One test per row of the Errors table in docs/05-INTEGRATIONS.md.
  group('errors', () {
    test('401 when signed out: sign in again', () async {
      server.replies.add(const _Reply(401, {'message': 'Invalid API key'}));
      final r = await client().searchByHash('abc');
      expect(r.errorOrNull?.code, LumeErrorCode.unauthorized);
      expect(r.errorOrNull?.message, 'Sign in again.');
    });

    test('401 with an expired token renews it and retries', () async {
      final c = client();
      await signIn(c);
      server.replies.addAll([
        const _Reply(401, {'message': 'token expired'}),
        const _Reply(200, {'token': 'jwt-2', 'user': <String, dynamic>{}}),
        const _Reply(200, _searchBody),
      ]);
      final r = await c.searchByHash('abc');
      expect(r.isSuccess, isTrue);
      expect(store.values[SecureKeys.osToken], 'jwt-2');
      expect(server.requests.last.headers['Authorization'], 'Bearer jwt-2');
    });

    test('401 that renewing cannot fix signs out, keeps username', () async {
      final c = client();
      await signIn(c);
      server.replies.addAll([const _Reply(401), const _Reply(401)]);
      final r = await c.download(1);
      expect(r.errorOrNull?.code, LumeErrorCode.unauthorized);
      expect(await c.isSignedIn(), isFalse);
      expect(store.values.containsKey(SecureKeys.osPassword), isFalse);
      expect(store.values[SecureKeys.osUsername], 'sam');
    });

    test('406 daily quota used', () async {
      server.replies.add(
        const _Reply(406, {
          'requests': 6,
          'remaining': -1,
          'message': 'You have downloaded your allowed 5 subtitles for 24h.',
          'reset_time_utc': '2026-12-13T04:00:00.000Z',
        }),
      );
      final e = (await client().download(1)).errorOrNull!;
      expect(e.code, LumeErrorCode.quotaExceeded);
      final quota = e.cause! as OsQuota;
      expect(quota.resetTimeUtc, DateTime.utc(2026, 12, 13, 4));
    });

    test('403 with a quota message is the quota', () async {
      server.replies.add(
        const _Reply(403, {'message': 'Download quota exceeded'}),
      );
      final e = (await client().download(1)).errorOrNull!;
      expect(e.code, LumeErrorCode.quotaExceeded);
    });

    test('403 without a quota message is a key problem', () async {
      server.replies.add(
        const _Reply(403, {'message': 'You cannot consume this service'}),
      );
      final e = (await client().searchByHash('abc')).errorOrNull!;
      expect(e.code, LumeErrorCode.unauthorized);
    });

    test('429 backs off 1s, 2s, 4s and then succeeds', () async {
      server.replies.addAll([
        const _Reply(429),
        const _Reply(429),
        const _Reply(429),
        const _Reply(200, _searchBody),
      ]);
      final r = await client().searchByHash('abc');
      expect(r.isSuccess, isTrue);
      expect(sleeps, openSubtitlesRetryDelays);
      expect(server.requests, hasLength(4));
    });

    test('429 after the last retry gives up', () async {
      server.replies.addAll(List.filled(4, const _Reply(429)));
      final r = await client().searchByHash('abc');
      expect(r.errorOrNull?.code, LumeErrorCode.rateLimited);
      expect(sleeps, hasLength(3));
    });

    test('offline', () async {
      server.replies.add(const _Reply.offline());
      final r = await client().searchByQuery('bunny');
      expect(r.errorOrNull?.code, LumeErrorCode.network);
      expect(r.errorOrNull?.message, "You're offline.");
    });

    test('other server errors are reported as unknown', () async {
      server.replies.add(const _Reply(503));
      final r = await client().searchByHash('abc');
      expect(r.errorOrNull?.code, LumeErrorCode.unknown);
    });

    test('errors never carry the key, token or password', () async {
      final c = client();
      await signIn(c);
      server.replies.add(const _Reply.offline());
      final r = await c.download(1);
      final text = '${r.errorOrNull}';
      for (final secret in ['built-in-key', 'jwt-1', 'pw-secret']) {
        expect(text, isNot(contains(secret)));
      }
    });
  });
}
