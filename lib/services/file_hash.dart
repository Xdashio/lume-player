import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Bytes read from each end of the file for the moviehash (64 KiB).
const moviehashChunk = 65536;

/// Smallest file the moviehash is used for: both chunks must fit.
const moviehashMinSize = moviehashChunk * 2;

/// Media key of the file at [path], computed in an isolate (docs/03 —
/// Media key). Survives rename and move.
///
/// Throws [FileSystemException] when the file can't be read.
Future<String> computeMediaKey(String path) =>
    Isolate.run(() => mediaKeySync(path));

/// Media key of the file at [path]: the OpenSubtitles moviehash, or
/// `sha1(path)` for files under [moviehashMinSize] (docs/03).
String mediaKeySync(String path) {
  final file = File(path);
  final size = file.lengthSync();
  if (size < moviehashMinSize) {
    return sha1.convert(utf8.encode(path)).toString();
  }
  final raf = file.openSync();
  try {
    return moviehash(raf, size);
  } finally {
    raf.closeSync();
  }
}

/// OpenSubtitles moviehash: file size plus the 64-bit little-endian words
/// of the first and last 64 KiB, kept to 64 bits, as 16 hex digits.
///
/// [size] must be at least [moviehashMinSize].
String moviehash(RandomAccessFile file, int size) {
  // Dart ints are 64-bit and wrap on overflow, which is the 2^64 modulo
  // the algorithm needs.
  var hash = size;
  for (final offset in [0, size - moviehashChunk]) {
    file.setPositionSync(offset);
    final bytes = file.readSync(moviehashChunk);
    final words = ByteData.sublistView(bytes);
    for (var i = 0; i + 8 <= bytes.length; i += 8) {
      hash += words.getUint64(i, Endian.little);
    }
  }
  return BigInt.from(hash).toUnsigned(64).toRadixString(16).padLeft(16, '0');
}
