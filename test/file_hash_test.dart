import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/file_hash.dart';

void main() {
  late Directory dir;

  String write(String name, List<int> bytes) {
    final file = File('${dir.path}/$name')..writeAsBytesSync(bytes);
    return file.path;
  }

  setUp(() => dir = Directory.systemTemp.createTempSync('lume_hash_'));
  tearDown(() => dir.deleteSync(recursive: true));

  // Expected values come from an independent Python implementation of the
  // OpenSubtitles algorithm (struct '<Q' sums, mod 2^64).
  group('moviehash vectors', () {
    test('zeros: hash is the size', () {
      final path = write('zeros.bin', Uint8List(131072));
      expect(mediaKeySync(path), '0000000000020000');
    });

    test('all 0xFF wraps around 2^64', () {
      final path = write('ff.bin', List.filled(131072, 0xFF));
      expect(mediaKeySync(path), '000000000001c000');
    });

    test('pattern, ends overlap nothing', () {
      final bytes = [for (var i = 0; i < 200000; i++) (i * 31 + 7) & 0xFF];
      final path = write('pattern.bin', bytes);
      expect(mediaKeySync(path), '5f9fe02060a3cd40');
    });
  });

  test('small files fall back to sha1 of the path', () {
    final path = write('tiny.mkv', [1, 2, 3]);
    expect(mediaKeySync(path), sha1.convert(utf8.encode(path)).toString());
  });

  test('same content, new name: same key (survives rename)', () {
    final bytes = [for (var i = 0; i < 140000; i++) i & 0xFF];
    final a = write('a.mkv', bytes);
    final key = mediaKeySync(a);
    final b = File(a).renameSync('${dir.path}/renamed.mkv').path;
    expect(mediaKeySync(b), key);
  });

  test('computeMediaKey runs in an isolate and matches', () async {
    final path = write('zeros.bin', Uint8List(131072));
    expect(await computeMediaKey(path), '0000000000020000');
  });

  test('a missing file throws', () {
    expect(
      () => mediaKeySync('${dir.path}/gone.mkv'),
      throwsA(isA<FileSystemException>()),
    );
  });
}
