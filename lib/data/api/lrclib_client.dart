import 'package:dio/dio.dart';
import 'package:lume/core/app_info.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lrclib_client.g.dart';

/// LRCLIB, free synced lyrics with no key (docs/05 · LRCLIB).
const lrclibBaseUrl = 'https://lrclib.net/api';

/// LRCLIB asks clients to name themselves and link a homepage.
const lrclibUserAgent =
    '$lumeUserAgent (https://github.com/Xdashio/lume-player)';

/// One lyrics record from `/get` or `/search`.
class LrclibRecord {
  const LrclibRecord({
    required this.id,
    required this.trackName,
    required this.artistName,
    this.albumName = '',
    this.duration,
    this.instrumental = false,
    this.plainLyrics,
    this.syncedLyrics,
  });

  /// Reads one record, or null when it lacks a name.
  static LrclibRecord? fromJson(Map<String, dynamic> json) {
    final track = json['trackName'] ?? json['name'];
    final artist = json['artistName'];
    if (track is! String || artist is! String) return null;
    final seconds = json['duration'];
    return LrclibRecord(
      id: (json['id'] as num?)?.toInt() ?? 0,
      trackName: track,
      artistName: artist,
      albumName: json['albumName'] as String? ?? '',
      duration: seconds is num
          ? Duration(milliseconds: (seconds * 1000).round())
          : null,
      instrumental: json['instrumental'] == true,
      plainLyrics: _text(json['plainLyrics']),
      syncedLyrics: _text(json['syncedLyrics']),
    );
  }

  final int id;
  final String trackName;
  final String artistName;
  final String albumName;
  final Duration? duration;

  /// The track has no words; LRCLIB then gives no lyrics.
  final bool instrumental;
  final String? plainLyrics;

  /// LRC text, when LRCLIB has timings for the song.
  final String? syncedLyrics;

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;
}

/// Calls LRCLIB's `/get` and `/search`. Every call answers with a
/// `Result`; nothing throws at its caller.
class LrclibClient {
  // ignore: prefer_initializing_formals, the options are set on the way in.
  LrclibClient({required Dio dio}) : _dio = dio {
    dio.options
      ..baseUrl = lrclibBaseUrl
      ..headers['User-Agent'] = lrclibUserAgent
      ..validateStatus = ((_) => true)
      ..responseType = ResponseType.json;
  }

  final Dio _dio;

  /// The record for exactly this track, or null when LRCLIB has none
  /// (404). LRCLIB matches the duration within ±2 s itself.
  Future<Result<LrclibRecord?, LumeError>> get({
    required String track,
    required String artist,
    required String album,
    required Duration duration,
  }) async {
    final result = await _send('/get', {
      'track_name': track,
      'artist_name': artist,
      'album_name': album,
      'duration': (duration.inMilliseconds / 1000).round(),
    });
    switch (result) {
      case Failure(:final error):
        return Result.failure(error);
      case Success(:final value):
        return Result.success(
          value is Map<String, dynamic> ? LrclibRecord.fromJson(value) : null,
        );
    }
  }

  /// Records that LRCLIB finds for [track] by [artist], in LRCLIB's order.
  /// An empty list when nothing matches.
  Future<Result<List<LrclibRecord>, LumeError>> search({
    required String track,
    required String artist,
  }) async {
    final result = await _send('/search', {
      'track_name': track,
      if (artist.trim().isNotEmpty) 'artist_name': artist,
    });
    switch (result) {
      case Failure(:final error):
        return Result.failure(error);
      case Success(:final value):
        return Result.success([
          if (value is List)
            for (final item in value)
              if (item is Map<String, dynamic>) ?LrclibRecord.fromJson(item),
        ]);
    }
  }

  /// The decoded body of a 2xx answer; null for a 404.
  Future<Result<Object?, LumeError>> _send(
    String path,
    Map<String, Object> query,
  ) async {
    final Response<Object?> response;
    try {
      response = await _dio.get<Object?>(path, queryParameters: query);
    } on DioException catch (e) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.network,
          message: "Couldn't reach LRCLIB.",
          cause: e,
        ),
      );
    }
    final status = response.statusCode ?? 0;
    if (status >= 200 && status < 300) return Result.success(response.data);
    if (status == 404) return const Result.success(null);
    if (status == 429) {
      return const Result.failure(
        LumeError(
          code: LumeErrorCode.rateLimited,
          message: 'LRCLIB is busy. Try again in a moment.',
        ),
      );
    }
    return Result.failure(
      LumeError(
        code: LumeErrorCode.network,
        message: 'LRCLIB answered $status.',
      ),
    );
  }
}

/// The app's LRCLIB client.
@Riverpod(keepAlive: true)
LrclibClient lrclibClient(Ref ref) => LrclibClient(
  dio: Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
    ),
  ),
);
