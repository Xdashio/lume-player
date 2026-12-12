import 'dart:io';

import 'package:lume/core/errors.dart';
import 'package:lume/core/filename_parser.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'subtitle_service.g.dart';

/// How long an online search stays cached (docs/05).
const onlineSearchCacheTime = Duration(hours: 24);

/// What an online search found.
class OnlineSearch {
  const OnlineSearch({required this.results, required this.byHash});

  final List<OsSubtitle> results;

  /// True when the results matched the file itself (moviehash); false
  /// when they came from a search by the title in the file's name.
  final bool byHash;
}

/// One language of online results, best first.
class OnlineLanguage {
  const OnlineLanguage(this.code, this.results);

  /// OpenSubtitles language code, e.g. `en`, `pt-BR`.
  final String code;
  final List<OsSubtitle> results;
}

/// A subtitle file downloaded and saved for a video.
class DownloadedSubtitle {
  const DownloadedSubtitle({required this.path, this.remaining});

  final String path;

  /// Downloads left today, or null when the file was already saved and no
  /// download was used.
  final int? remaining;
}

/// Groups [results] by language: [preferred] languages first (in their
/// order), then by number of results. Within a language, exact file
/// matches come first, then the most downloaded (docs/05 — Flow).
List<OnlineLanguage> groupByLanguage(
  List<OsSubtitle> results, {
  List<String> preferred = const [],
}) {
  final groups = <String, List<OsSubtitle>>{};
  for (final r in results) {
    if (r.language.isEmpty) continue;
    groups.putIfAbsent(r.language, () => []).add(r);
  }
  final pref = [for (final l in preferred) l.toLowerCase()];
  int rank(String code) {
    final lower = code.toLowerCase();
    final base = lower.split('-').first;
    final i = pref.indexWhere((l) => l == lower || l == base);
    return i < 0 ? pref.length : i;
  }

  final languages = [
    for (final MapEntry(:key, :value) in groups.entries)
      OnlineLanguage(
        key,
        value..sort((a, b) {
          if (a.hashMatch != b.hashMatch) return a.hashMatch ? -1 : 1;
          return b.downloadCount.compareTo(a.downloadCount);
        }),
      ),
  ];
  return languages..sort((a, b) {
    final byPref = rank(a.code).compareTo(rank(b.code));
    if (byPref != 0) return byPref;
    final byCount = b.results.length.compareTo(a.results.length);
    if (byCount != 0) return byCount;
    return a.code.compareTo(b.code);
  });
}

/// Whether [mediaKey] is an OpenSubtitles moviehash (small files are keyed
/// by a path hash instead, docs/03).
bool isMovieHash(String mediaKey) =>
    RegExp(r'^[0-9a-f]{16}$').hasMatch(mediaKey);

/// Online subtitles: search, download and save (docs/05 — Flow).
class SubtitleService {
  SubtitleService({
    required this._client,
    required Future<Directory> Function() subtitlesDir,
    this._now = DateTime.now,
  }) : _dir = subtitlesDir;

  final OpenSubtitlesClient _client;
  final Future<Directory> Function() _dir;
  final DateTime Function() _now;
  final _cache = <String, ({DateTime at, OnlineSearch search})>{};

  /// Searches for the video at [path]: by its hash first, then by the
  /// title in its name when the hash finds nothing. Cached for 24 hours
  /// per media key unless [refresh].
  Future<Result<OnlineSearch, LumeError>> searchOnline({
    required String mediaKey,
    required String path,
    bool refresh = false,
  }) => _cached('key:$mediaKey', refresh, () async {
    if (isMovieHash(mediaKey)) {
      final byHash = await _client.searchByHash(mediaKey);
      switch (byHash) {
        case Failure(:final error):
          return Result.failure(error);
        case Success(:final value) when value.results.isNotEmpty:
          return Result.success(
            OnlineSearch(results: value.results, byHash: true),
          );
        case Success():
          break;
      }
    }
    final name = parseFileName(path);
    return _byQuery(
      name.title,
      year: name.year,
      season: name.season,
      episode: name.episode,
    );
  });

  /// Searches by a title the person typed (Search online page).
  Future<Result<OnlineSearch, LumeError>> searchTitle(
    String title, {
    int? year,
    int? season,
    int? episode,
  }) {
    final key = 'q:${title.trim().toLowerCase()}|$year|$season|$episode';
    return _cached(
      key,
      false,
      () => _byQuery(title, year: year, season: season, episode: episode),
    );
  }

  /// Downloads [subtitle] for the video with [mediaKey] and saves it as
  /// `<appSupport>/subtitles/<mediaKey>/<file_id>.<lang>.<ext>`. A file
  /// saved before is reused without using a download.
  Future<Result<DownloadedSubtitle, LumeError>> download(
    OsSubtitle subtitle, {
    required String mediaKey,
  }) async {
    final dir = Directory(p.join((await _dir()).path, mediaKey));
    final file = File(p.join(dir.path, savedFileName(subtitle)));
    if (file.existsSync() && file.lengthSync() > 0) {
      return Result.success(DownloadedSubtitle(path: file.path));
    }
    final link = await _client.download(subtitle.fileId);
    switch (link) {
      case Failure(:final error):
        return Result.failure(error);
      case Success(value: final d):
        final bytes = await _client.fetch(d.link);
        switch (bytes) {
          case Failure(:final error):
            return Result.failure(error);
          case Success(:final value):
            try {
              await dir.create(recursive: true);
              await file.writeAsBytes(value, flush: true);
            } on FileSystemException catch (e) {
              return Result.failure(
                LumeError(
                  code: LumeErrorCode.unknown,
                  message: "Couldn't save the subtitle file.",
                  cause: e.osError?.message,
                ),
              );
            }
            return Result.success(
              DownloadedSubtitle(path: file.path, remaining: d.remaining),
            );
        }
    }
  }

  /// `<file_id>.<lang>.<ext>`: the language goes in the name so the track
  /// is labelled by it ("English — external"), as for other sidecars.
  static String savedFileName(OsSubtitle subtitle) {
    final ext = p.extension(subtitle.fileName).replaceFirst('.', '');
    final safeExt =
        RegExp(r'^(srt|ass|ssa|vtt|sub)$').hasMatch(ext.toLowerCase())
        ? ext.toLowerCase()
        : 'srt';
    final lang = subtitle.language.toLowerCase().split('-').first;
    final safeLang = RegExp(r'^[a-z]{2,3}$').hasMatch(lang) ? lang : 'und';
    return '${subtitle.fileId}.$safeLang.$safeExt';
  }

  Future<Result<OnlineSearch, LumeError>> _byQuery(
    String title, {
    int? year,
    int? season,
    int? episode,
  }) async {
    if (title.trim().isEmpty) {
      return const Result.success(OnlineSearch(results: [], byHash: false));
    }
    final r = await _client.searchByQuery(
      title,
      year: year,
      season: season,
      episode: episode,
    );
    return switch (r) {
      Failure(:final error) => Result.failure(error),
      Success(:final value) => Result.success(
        OnlineSearch(results: value.results, byHash: false),
      ),
    };
  }

  Future<Result<OnlineSearch, LumeError>> _cached(
    String key,
    bool refresh,
    Future<Result<OnlineSearch, LumeError>> Function() load,
  ) async {
    final hit = _cache[key];
    if (!refresh &&
        hit != null &&
        _now().difference(hit.at) < onlineSearchCacheTime) {
      return Result.success(hit.search);
    }
    final result = await load();
    if (result case Success(:final value)) {
      _cache[key] = (at: _now(), search: value);
    }
    return result;
  }
}

/// Where downloaded subtitles are kept: `<appSupport>/subtitles/`.
Future<Directory> appSubtitlesDir() async {
  final support = await getApplicationSupportDirectory();
  return Directory(p.join(support.path, 'subtitles'));
}

/// The app's online subtitle service.
@Riverpod(keepAlive: true)
SubtitleService subtitleService(Ref ref) => SubtitleService(
  client: ref.watch(openSubtitlesClientProvider),
  subtitlesDir: appSubtitlesDir,
);
