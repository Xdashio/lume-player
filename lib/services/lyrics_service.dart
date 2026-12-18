import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart' show Value;
import 'package:lume/core/result.dart';
import 'package:lume/data/api/lrclib_client.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/lrc.dart';
import 'package:lume/services/settings_service.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'lyrics_service.g.dart';

/// What a lookup found for a song.
enum LyricsKind {
  /// Time-stamped lines ([LyricsResult.lines]).
  synced,

  /// Text without timings ([LyricsResult.plain]).
  plain,

  /// The song has no words (LRCLIB says so).
  instrumental,

  /// Nothing found.
  none,
}

/// Where lyrics came from: the `lyrics.source` column (docs/03).
enum LyricsSource {
  embedded('embedded'),
  lrcFile('lrc_file'),
  lrclib('lrclib'),
  none('none');

  const LyricsSource(this.column);

  /// The value stored in `lyrics.source`.
  final String column;

  static LyricsSource fromColumn(String value) => values.firstWhere(
    (s) => s.column == value,
    orElse: () => LyricsSource.none,
  );
}

/// Lyrics for one song, ready for the lyrics view.
@immutable
class LyricsResult {
  const LyricsResult({
    required this.kind,
    required this.source,
    this.lines = const [],
    this.plain,
    this.offline = false,
  });

  const LyricsResult.none({this.offline = false})
    : kind = LyricsKind.none,
      source = LyricsSource.none,
      lines = const [],
      plain = null;

  final LyricsKind kind;
  final LyricsSource source;

  /// Synced lines, sorted by time (empty unless [kind] is synced).
  final List<LyricLine> lines;

  /// Plain text (only when [kind] is plain).
  final String? plain;

  /// LRCLIB couldn't be reached, so the answer may change on Retry.
  /// Such a miss isn't cached.
  final bool offline;
}

/// Finds lyrics for library songs, in docs/05's order: the embedded tag,
/// a sidecar `.lrc`, LRCLIB `/get`, LRCLIB `/search`. Every answer is
/// cached in the `lyrics` table, misses too; a miss is looked up online
/// again only after [noneRetryAfter] (local files are checked each time,
/// as that is cheap).
class LyricsService {
  LyricsService(
    this._db,
    this._lrclib, {
    Future<String?> Function(String path)? readEmbedded,
    DateTime Function()? now,
    void Function(String message)? log,
  }) : _readEmbedded = readEmbedded ?? _embeddedOffThread,
       _now = now ?? DateTime.now,
       _log = log ?? ((_) {});

  final AppDatabase _db;
  final LrclibClient _lrclib;
  final Future<String?> Function(String path) _readEmbedded;
  final DateTime Function() _now;
  final void Function(String message) _log;

  /// How long a cached "no lyrics" stands before LRCLIB is asked again.
  static const noneRetryAfter = Duration(days: 30);

  /// How far LRCLIB's duration may be from the song's (docs/05).
  static const durationTolerance = Duration(seconds: 2);

  /// Lyrics for [track]. With [retry] (the Retry button), the cache is
  /// skipped and every source is asked again.
  Future<LyricsResult> lyricsFor(Track track, {bool retry = false}) async {
    final cached = retry ? null : await _db.lyricsDao.getForTrack(track.id);
    if (cached != null) {
      final source = LyricsSource.fromColumn(cached.source);
      if (source != LyricsSource.none) return _fromRow(cached);
    }

    final local = await _local(track);
    if (local != null) return _save(track, local);

    final staleNone =
        cached == null || _now().difference(cached.fetchedAt) >= noneRetryAfter;
    if (!staleNone) return const LyricsResult.none();

    final online = await _online(track);
    if (online == null) return const LyricsResult.none(offline: true);
    return _save(track, online);
  }

  /// Keeps the words in the file at [path] (a `.lrc` or `.txt` the user
  /// picked) as [track]'s lyrics, shown as from a lyrics file. The song's
  /// folder isn't touched. Null when the file can't be read or is empty.
  Future<LyricsResult?> importFile(Track track, String path) async {
    final String text;
    try {
      text = decodeLyricsFile(await File(path).readAsBytes());
    } on FileSystemException {
      return null;
    }
    if (text.trim().isEmpty) return null;
    return _save(track, _Found.text(text, LyricsSource.lrcFile));
  }

  /// The embedded tag, else a sidecar `.lrc`.
  Future<_Found?> _local(Track track) async {
    if (track.hasEmbeddedLyrics) {
      final text = await _readEmbedded(track.path);
      if (text != null && text.trim().isNotEmpty) {
        return _Found.text(text, LyricsSource.embedded);
      }
    }
    for (final candidate in _sidecars(track.path)) {
      final file = File(candidate);
      if (!file.existsSync()) continue;
      try {
        final text = decodeLyricsFile(await file.readAsBytes());
        if (text.trim().isEmpty) continue;
        return _Found.text(text, LyricsSource.lrcFile);
      } on FileSystemException {
        continue;
      }
    }
    return null;
  }

  /// `song.lrc` and `song.mp3.lrc` next to the song (either case).
  static List<String> _sidecars(String path) {
    final stem = p.withoutExtension(path);
    return ['$stem.lrc', '$stem.LRC', '$path.lrc', '$path.LRC'];
  }

  /// LRCLIB `/get`, then `/search`. Null when LRCLIB couldn't be reached;
  /// a [_Found] with no text when it has nothing.
  Future<_Found?> _online(Track track) async {
    final duration = Duration(milliseconds: track.durationMs);
    final canGet =
        track.artist.trim().isNotEmpty &&
        track.album.trim().isNotEmpty &&
        track.durationMs > 0;
    if (canGet) {
      final got = await _lrclib.get(
        track: track.title,
        artist: track.artist,
        album: track.album,
        duration: duration,
      );
      switch (got) {
        case Failure(:final error):
          _log('lyrics: LRCLIB get failed for ${track.id}: ${error.message}');
          return null;
        case Success(:final value):
          final found = value == null ? null : _fromRecord(value);
          if (found != null && _durationFits(value!, duration)) {
            _log('lyrics: LRCLIB get matched ${track.id} (${value.id})');
            return found;
          }
      }
    }

    final searched = await _lrclib.search(
      track: track.title,
      artist: track.artist,
    );
    switch (searched) {
      case Failure(:final error):
        _log('lyrics: LRCLIB search failed for ${track.id}: ${error.message}');
        return null;
      case Success(:final value):
        final best = bestMatch(value, track);
        if (best == null) {
          _log('lyrics: none for ${track.id} (${value.length} results)');
          return const _Found.none();
        }
        _log('lyrics: LRCLIB search matched ${track.id} (${best.id})');
        return _fromRecord(best);
    }
  }

  /// The best of [records] for [track]: artist and title must match
  /// (case, accents and extras like "(Remastered)" aside), the duration
  /// within ±2 s; synced lyrics beat plain, then the closer duration.
  @visibleForTesting
  static LrclibRecord? bestMatch(List<LrclibRecord> records, Track track) {
    final duration = Duration(milliseconds: track.durationMs);
    final title = _norm(track.title);
    final artist = _norm(track.artist);
    LrclibRecord? best;
    var bestScore = -1 << 30;
    for (final r in records) {
      if (!r.instrumental && r.syncedLyrics == null && r.plainLyrics == null) {
        continue;
      }
      if (!_durationFits(r, duration)) continue;
      if (!_sameName(_norm(r.trackName), title)) continue;
      if (artist.isNotEmpty && !_sameName(_norm(r.artistName), artist)) {
        continue;
      }
      final gap = track.durationMs <= 0
          ? 0
          : (r.duration!.inMilliseconds - track.durationMs).abs();
      final score = (r.syncedLyrics != null ? 1 << 20 : 0) - gap;
      if (score > bestScore) {
        best = r;
        bestScore = score;
      }
    }
    return best;
  }

  static bool _durationFits(LrclibRecord r, Duration duration) {
    if (duration <= Duration.zero) return true; // Unknown: can't check.
    final theirs = r.duration;
    if (theirs == null) return false;
    return (theirs - duration).abs() <= durationTolerance;
  }

  static bool _sameName(String a, String b) =>
      a.isNotEmpty &&
      b.isNotEmpty &&
      (a == b || a.contains(b) || b.contains(a));

  /// Lower case, accents folded, bracketed extras and punctuation gone.
  static String _norm(String value) {
    var s = value.toLowerCase();
    s = s.replaceAll(RegExp(r'\s*[\(\[][^\)\]]*[\)\]]'), ' ');
    s = s.replaceAll(
      RegExp(r'\s+-\s+.*(remaster|live|version|edit|mix).*'),
      '',
    );
    const from = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
    const to = 'aaaaaaceeeeiiiinooooouuuuyy';
    final out = StringBuffer();
    for (final rune in s.runes) {
      final ch = String.fromCharCode(rune);
      final i = from.indexOf(ch);
      out.write(i >= 0 ? to[i] : ch);
    }
    return out
        .toString()
        .replaceAll('&', 'and')
        .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
        .trim();
  }

  static _Found? _fromRecord(LrclibRecord r) {
    if (r.instrumental) return const _Found.instrumental();
    if (r.syncedLyrics != null) {
      return _Found(LyricsSource.lrclib, synced: r.syncedLyrics);
    }
    if (r.plainLyrics != null) {
      return _Found(LyricsSource.lrclib, plain: r.plainLyrics);
    }
    return null;
  }

  Future<LyricsResult> _save(Track track, _Found found) async {
    await _db.lyricsDao.upsertLyrics(
      LyricsCompanion(
        trackId: Value(track.id),
        synced: Value(found.synced),
        plain: Value(found.plain),
        source: Value(found.source.column),
        fetchedAt: Value(_now()),
      ),
    );
    return _result(found.source, synced: found.synced, plain: found.plain);
  }

  Future<LyricsResult> _fromRow(Lyric row) => _result(
    LyricsSource.fromColumn(row.source),
    synced: row.synced,
    plain: row.plain,
  );

  /// A cached LRCLIB row with no text is an instrumental.
  static Future<LyricsResult> _result(
    LyricsSource source, {
    String? synced,
    String? plain,
  }) async {
    if (source == LyricsSource.none) return const LyricsResult.none();
    if (synced != null) {
      final lines = await parseLrcInIsolate(synced);
      if (lines.isNotEmpty) {
        return LyricsResult(
          kind: LyricsKind.synced,
          source: source,
          lines: lines,
        );
      }
    }
    final text = plain ?? synced;
    if (text != null && text.trim().isNotEmpty) {
      return LyricsResult(
        kind: LyricsKind.plain,
        source: source,
        plain: text.trim(),
      );
    }
    if (source == LyricsSource.lrclib) {
      return const LyricsResult(
        kind: LyricsKind.instrumental,
        source: LyricsSource.lrclib,
      );
    }
    return const LyricsResult.none();
  }

  static Future<String?> _embeddedOffThread(String path) =>
      Isolate.run(() => readEmbeddedLyrics(path));
}

/// A lookup's find, as it is cached: LRC text, plain text, both empty
/// for an instrumental, or [LyricsSource.none].
class _Found {
  const _Found(this.source, {this.synced, this.plain});

  /// Local text: synced when it carries LRC stamps, else plain.
  factory _Found.text(String text, LyricsSource source) =>
      isLrc(text) ? _Found(source, synced: text) : _Found(source, plain: text);

  const _Found.instrumental() : this(LyricsSource.lrclib);

  const _Found.none() : this(LyricsSource.none);

  final LyricsSource source;
  final String? synced;
  final String? plain;
}

/// The app's lyrics lookup.
@Riverpod(keepAlive: true)
LyricsService lyricsService(Ref ref) {
  final log = ref.watch(loggingServiceProvider);
  return LyricsService(
    ref.watch(appDatabaseProvider),
    ref.watch(lrclibClientProvider),
    log: (m) => unawaited(log.info('lyrics', m)),
  );
}
