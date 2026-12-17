import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;
import 'package:lume/services/art_palette.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Longest side of a cached cover, in pixels (docs/03).
const coverSize = 512;

/// Image files in an album folder taken as its cover, best first.
const coverFileNames = ['cover', 'folder', 'front', 'album'];
const _imageExtensions = {'.jpg', '.jpeg', '.png'};

/// Tracks read for an embedded picture before giving up on an album.
const _tracksToTry = 8;

/// Finds album art for the album made of [trackPaths] and caches it in
/// [artDir] as `<sha1>.jpg`, at most [coverSize] px on its longest side,
/// with its [ArtPalette] beside it as `<sha1>.palette`.
/// Returns the sha1 (the album's `art_hash`), or null when the album has
/// no picture or the picture can't be decoded.
///
/// The picture is the first track's embedded one (the front cover if it
/// has several), else `cover.jpg`, `folder.jpg`, ... in the album folder.
/// Runs synchronously; [findCoverInIsolate] keeps it off the UI.
String? findCover(List<String> trackPaths, String artDir) {
  final source = _embedded(trackPaths) ?? _folderImage(trackPaths);
  if (source == null) return null;
  final hash = sha1.convert(source).toString();
  final out = File(p.join(artDir, '$hash.jpg'));
  if (out.existsSync()) return hash;
  final decoded = _decode(source);
  if (decoded == null) return null;
  final longest = decoded.width > decoded.height
      ? decoded.width
      : decoded.height;
  final resized = longest <= coverSize
      ? decoded
      : img.copyResize(
          decoded,
          width: decoded.width >= decoded.height ? coverSize : null,
          height: decoded.width >= decoded.height ? null : coverSize,
          interpolation: img.Interpolation.average,
        );
  out.parent.createSync(recursive: true);
  // Write next to the target and rename, so a reader never sees half.
  File('${out.path}.part')
    ..writeAsBytesSync(img.encodeJpg(resized, quality: 88))
    ..renameSync(out.path);
  // The colours come from the cached size, as a later read would (D-14).
  writePalette(artDir, hash, paletteOf(resized));
  return hash;
}

/// [findCover] in a background isolate.
Future<String?> findCoverInIsolate(List<String> trackPaths, String artDir) =>
    Isolate.run(() => findCover(trackPaths, artDir), debugName: 'cover-art');

/// `<appCache>/art`, where covers are cached.
Future<Directory> coverArtDirectory() async =>
    Directory(p.join((await getApplicationCacheDirectory()).path, 'art'));

/// The cached file for cover [hash] in [artDir].
File coverFile(String artDir, String hash) => File(p.join(artDir, '$hash.jpg'));

Uint8List? _embedded(List<String> trackPaths) {
  for (final path in trackPaths.take(_tracksToTry)) {
    try {
      final pictures = readMetadata(File(path), getImage: true).pictures;
      if (pictures.isEmpty) continue;
      final front = pictures.where(
        (pic) => pic.pictureType == PictureType.coverFront,
      );
      final picture = front.isEmpty ? pictures.first : front.first;
      if (picture.bytes.isNotEmpty) return picture.bytes;
    } on Object {
      // Unreadable tags: try the next track, then the folder.
    }
  }
  return null;
}

Uint8List? _folderImage(List<String> trackPaths) {
  final dirs = {for (final path in trackPaths) p.dirname(path)};
  for (final dir in dirs) {
    final List<FileSystemEntity> entries;
    try {
      entries = Directory(dir).listSync(followLinks: false);
    } on FileSystemException {
      continue;
    }
    File? best;
    var bestRank = coverFileNames.length;
    for (final entry in entries) {
      if (entry is! File) continue;
      final name = p.basename(entry.path).toLowerCase();
      if (!_imageExtensions.contains(p.extension(name))) continue;
      final rank = coverFileNames.indexOf(p.withoutExtension(name));
      if (rank >= 0 && rank < bestRank) {
        best = entry;
        bestRank = rank;
      }
    }
    if (best != null) {
      try {
        return best.readAsBytesSync();
      } on FileSystemException {
        continue;
      }
    }
  }
  return null;
}

img.Image? _decode(Uint8List bytes) {
  try {
    return img.decodeImage(bytes);
  } on Object {
    return null;
  }
}
