import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// A reply from [FakeLrclib]: a status and JSON body, or no network.
class FakeReply {
  const FakeReply(this.status, this.body) : offline = false;
  const FakeReply.offline() : status = 0, body = null, offline = true;

  final int status;
  final Object? body;
  final bool offline;
}

/// Dio adapter standing in for LRCLIB: records requests, answers from
/// [replies] in order, and fails the test if it runs out.
class FakeLrclib implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final replies = <FakeReply>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (replies.isEmpty) {
      throw StateError('Unexpected request: ${options.uri}');
    }
    final reply = replies.removeAt(0);
    if (reply.offline) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'no network',
      );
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

/// An LRCLIB record as JSON.
Map<String, Object?> record({
  int id = 1,
  String track = 'Song',
  String artist = 'Band',
  String album = 'Album',
  double duration = 180,
  bool instrumental = false,
  String? plain,
  String? synced,
}) => {
  'id': id,
  'trackName': track,
  'artistName': artist,
  'albumName': album,
  'duration': duration,
  'instrumental': instrumental,
  'plainLyrics': plain,
  'syncedLyrics': synced,
};
