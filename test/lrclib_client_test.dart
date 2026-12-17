import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/data/api/lrclib_client.dart';

import 'support/fake_lrclib.dart';

void main() {
  late FakeLrclib server;
  late LrclibClient client;

  setUp(() {
    server = FakeLrclib();
    client = LrclibClient(dio: Dio()..httpClientAdapter = server);
  });

  test('get sends the track, album and rounded duration with the '
      'User-Agent, and reads synced lyrics', () async {
    server.replies.add(
      FakeReply(200, record(synced: '[00:01.00]Hi', duration: 181.6)),
    );
    final result = await client.get(
      track: 'Song',
      artist: 'Band',
      album: 'Album',
      duration: const Duration(milliseconds: 181400),
    );
    final r = result.valueOrNull!;
    expect(r.syncedLyrics, '[00:01.00]Hi');
    expect(r.duration, const Duration(milliseconds: 181600));
    final req = server.requests.single;
    expect(req.uri.toString(), startsWith('$lrclibBaseUrl/get?'));
    expect(req.uri.queryParameters, {
      'track_name': 'Song',
      'artist_name': 'Band',
      'album_name': 'Album',
      'duration': '181',
    });
    expect(req.headers['User-Agent'], lrclibUserAgent);
    expect(lrclibUserAgent, startsWith('Lume v'));
  });

  test('get reads plain-only and instrumental records', () async {
    server.replies
      ..add(FakeReply(200, record(plain: 'Words')))
      ..add(FakeReply(200, record(instrumental: true)));
    Future<LrclibRecord?> get() async => (await client.get(
      track: 'a',
      artist: 'b',
      album: 'c',
      duration: const Duration(seconds: 1),
    )).valueOrNull;

    final plain = (await get())!;
    expect(plain.plainLyrics, 'Words');
    expect(plain.syncedLyrics, isNull);
    final instrumental = (await get())!;
    expect(instrumental.instrumental, isTrue);
  });

  test('get answers null on 404', () async {
    server.replies.add(const FakeReply(404, {'code': 404}));
    final result = await client.get(
      track: 'a',
      artist: 'b',
      album: 'c',
      duration: const Duration(seconds: 1),
    );
    expect(result.isSuccess, isTrue);
    expect(result.valueOrNull, isNull);
  });

  test('search lists records and skips ones without a name', () async {
    server.replies.add(
      FakeReply(200, [
        record(synced: '[00:01.00]A'),
        {'id': 9},
        record(plain: 'B'),
      ]),
    );
    final result = await client.search(track: 'Song', artist: 'Band');
    expect(result.valueOrNull!.length, 2);
    expect(server.requests.single.uri.path, '/api/search');
    expect(server.requests.single.uri.queryParameters, {
      'track_name': 'Song',
      'artist_name': 'Band',
    });
  });

  test('network trouble and 429 come back as errors', () async {
    server.replies
      ..add(const FakeReply.offline())
      ..add(const FakeReply(429, {}))
      ..add(const FakeReply(500, {}));
    final offline = await client.search(track: 'a', artist: 'b');
    expect(offline.errorOrNull!.code, LumeErrorCode.network);
    final busy = await client.search(track: 'a', artist: 'b');
    expect(busy.errorOrNull!.code, LumeErrorCode.rateLimited);
    final broken = await client.search(track: 'a', artist: 'b');
    expect(broken.errorOrNull!.code, LumeErrorCode.network);
  });
}
