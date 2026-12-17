import 'dart:io';
import 'dart:isolate';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// Music file extensions the scanner reads (docs/03 — Scanning).
const musicExtensions = {
  '.mp3',
  '.flac',
  '.m4a',
  '.mp4',
  '.ogg',
  '.opus',
  '.wav',
  '.aiff',
  '.aif',
  '.ape',
};

/// Whether [path] has a music extension.
bool isMusicFile(String path) =>
    musicExtensions.contains(p.extension(path).toLowerCase());

/// Fallback names for missing tags.
const unknownArtist = 'Unknown Artist';
const unknownAlbum = 'Unknown Album';

/// A watched folder handed to the scanner.
typedef ScanRoot = ({int id, String path});

/// Tags read from one music file.
@immutable
class ScannedTrack {
  const ScannedTrack({
    required this.folderId,
    required this.path,
    required this.mtime,
    required this.title,
    required this.artist,
    required this.albumArtist,
    required this.album,
    required this.durationMs,
    this.trackNo,
    this.discNo,
    this.year,
    this.genre,
    this.codec,
    this.sampleRate,
    this.bitrate,
    this.hasEmbeddedLyrics = false,
  });

  /// Reads [path]'s tags (no pictures). A file whose tags can't be read
  /// is still listed, titled by its file name.
  factory ScannedTrack.read({
    required int folderId,
    required String path,
    required int mtime,
  }) {
    final tags = _readTags(path);
    final artist = _clean(tags?.artist) ?? unknownArtist;
    return ScannedTrack(
      folderId: folderId,
      path: path,
      mtime: mtime,
      title: _clean(tags?.title) ?? p.basenameWithoutExtension(path),
      artist: artist,
      // docs/03: album_artist falls back to artist.
      albumArtist: _clean(tags?.albumArtist) ?? artist,
      album: _clean(tags?.album) ?? unknownAlbum,
      durationMs: tags?.duration?.inMilliseconds ?? 0,
      trackNo: _positive(tags?.trackNo),
      discNo: _positive(tags?.discNo),
      year: _positive(tags?.year),
      genre: _clean(tags?.genre),
      codec: p.extension(path).replaceFirst('.', '').toUpperCase(),
      sampleRate: _positive(tags?.sampleRate),
      bitrate: _positive(tags?.bitrate),
      hasEmbeddedLyrics: _clean(tags?.lyrics) != null,
    );
  }

  final int folderId;
  final String path;
  final int mtime;
  final String title;
  final String artist;
  final String albumArtist;
  final String album;
  final int durationMs;
  final int? trackNo;
  final int? discNo;
  final int? year;
  final String? genre;
  final String? codec;
  final int? sampleRate;
  final int? bitrate;
  final bool hasEmbeddedLyrics;
}

/// The tags the library keeps, whatever the file format.
typedef _Tags = ({
  String? title,
  String? artist,
  String? albumArtist,
  String? album,
  Duration? duration,
  int? trackNo,
  int? discNo,
  int? year,
  String? genre,
  int? sampleRate,
  int? bitrate,
  String? lyrics,
});

_Tags? _readTags(String path) {
  final file = File(path);
  try {
    // The package's common view puts an MP3's album artist (TPE2) in
    // place of its artist (TPE1), so MP3 tags are mapped here.
    if (p.extension(path).toLowerCase() == '.mp3') {
      final tag = readAllMetadata(file);
      if (tag is Mp3Metadata) {
        return (
          title: tag.songName,
          artist: tag.leadPerformer ?? tag.originalArtist,
          albumArtist: tag.bandOrOrchestra,
          album: tag.album,
          duration: tag.duration,
          trackNo: tag.trackNumber,
          discNo: tag.discNumber,
          year: tag.originalReleaseYear ?? tag.year,
          genre: tag.genres.firstOrNull,
          sampleRate: tag.samplerate,
          bitrate: tag.bitrate,
          lyrics: tag.lyric,
        );
      }
    }
    // MP4/M4A tags carry no album artist here; it falls back to artist.
    final meta = readMetadata(file);
    return (
      title: meta.title,
      artist: meta.artist,
      albumArtist: meta.albumArtist,
      album: meta.album,
      duration: meta.duration,
      trackNo: meta.trackNumber,
      discNo: meta.discNumber,
      year: meta.year?.year,
      genre: meta.genres.firstOrNull,
      sampleRate: meta.sampleRate,
      bitrate: meta.bitrate,
      lyrics: meta.lyrics,
    );
  } on Object {
    return null;
  }
}

/// The lyrics tag of the audio file at [path] (ID3 USLT, Vorbis LYRICS,
/// MP4 ©lyr), or null when it has none or can't be read. Reads the file:
/// call it off the UI isolate.
String? readEmbeddedLyrics(String path) => _clean(_readTags(path)?.lyrics);

String? _clean(String? value) {
  final text = value?.replaceAll('\u0000', '').trim();
  return text == null || text.isEmpty ? null : text;
}

int? _positive(int? value) => value == null || value <= 0 ? null : value;

/// What the scanner sends back, in order: one [ScanTotal], then
/// [ScanTracks] batches and [ScanCount] updates, then one [ScanDone].
sealed class ScanMessage {
  const ScanMessage();
}

/// How many music files the walk found.
final class ScanTotal extends ScanMessage {
  const ScanTotal(this.total, {required this.missingRoots});
  final int total;

  /// Watched folders that don't exist now (unplugged drive): their tracks
  /// are kept.
  final List<int> missingRoots;
}

/// New or changed files, with their tags.
final class ScanTracks extends ScanMessage {
  const ScanTracks(this.tracks, this.scanned);
  final List<ScannedTrack> tracks;
  final int scanned;
}

/// Files looked at so far.
final class ScanCount extends ScanMessage {
  const ScanCount(this.scanned);
  final int scanned;
}

/// The walk ended; [vanished] are known paths no longer on disk.
final class ScanDone extends ScanMessage {
  const ScanDone(this.vanished);
  final List<String> vanished;
}

/// Files read per message; small enough for steady progress.
const _batch = 25;

/// Walks [roots] in a background isolate and streams what it finds.
/// [known] maps each library path to its stored mtime: unchanged files
/// are not read again (docs/03 — Scanning, steps 1–2 and 5).
Stream<ScanMessage> scanInIsolate(
  List<ScanRoot> roots,
  Map<String, int> known,
) async* {
  final port = ReceivePort();
  final errors = ReceivePort();
  final isolate = await Isolate.spawn(
    _scan,
    (port.sendPort, roots, known),
    onError: errors.sendPort,
    debugName: 'library-scan',
  );
  final failed = errors.listen((error) {
    port.sendPort.send(
      StateError('library scan failed: ${(error as List).first}'),
    );
  });
  try {
    await for (final message in port) {
      if (message is StateError) throw message;
      yield message as ScanMessage;
      if (message is ScanDone) break;
    }
  } finally {
    await failed.cancel();
    errors.close();
    port.close();
    isolate.kill(priority: Isolate.immediate);
  }
}

void _scan((SendPort, List<ScanRoot>, Map<String, int>) args) {
  final (out, roots, known) = args;
  out.send(scanFolders(roots, known, out.send));
}

/// The scan itself, on the calling isolate: sends every message but the
/// last to [send] and returns the last ([ScanDone]).
ScanDone scanFolders(
  List<ScanRoot> roots,
  Map<String, int> known,
  void Function(ScanMessage) send,
) {
  final files = <(int, String, int)>[];
  final seen = <String>{};
  final missing = <int>[];
  final walked = <String>[];
  for (final root in roots) {
    final dir = Directory(root.path);
    if (!dir.existsSync()) {
      missing.add(root.id);
      continue;
    }
    walked.add(root.path);
    for (final file in _walk(dir)) {
      final path = file.path;
      if (!isMusicFile(path) || !seen.add(path)) continue;
      final int mtime;
      try {
        mtime = file.statSync().modified.millisecondsSinceEpoch;
      } on FileSystemException {
        continue;
      }
      files.add((root.id, path, mtime));
    }
  }
  send(ScanTotal(files.length, missingRoots: missing));

  var scanned = 0;
  var batch = <ScannedTrack>[];
  for (final (folderId, path, mtime) in files) {
    scanned++;
    if (known[path] != mtime) {
      batch.add(
        ScannedTrack.read(folderId: folderId, path: path, mtime: mtime),
      );
    }
    if (scanned % _batch == 0) {
      send(batch.isEmpty ? ScanCount(scanned) : ScanTracks(batch, scanned));
      batch = [];
    }
  }
  send(batch.isEmpty ? ScanCount(scanned) : ScanTracks(batch, scanned));

  // Only folders that were walked can tell a file is gone.
  final vanished = [
    for (final path in known.keys)
      if (!seen.contains(path) && walked.any((root) => p.isWithin(root, path)))
        path,
  ];
  return ScanDone(vanished);
}

/// Every file under [dir], skipping folders that can't be read.
Iterable<File> _walk(Directory dir) sync* {
  final pending = [dir];
  while (pending.isNotEmpty) {
    final List<FileSystemEntity> entries;
    try {
      entries = pending.removeLast().listSync(followLinks: false);
    } on FileSystemException {
      continue;
    }
    for (final entry in entries) {
      if (entry is File) {
        yield entry;
      } else if (entry is Directory) {
        pending.add(entry);
      }
    }
  }
}
