import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/lrc.dart';

Duration ms(int value) => Duration(milliseconds: value);

void main() {
  group('parseLrc', () {
    test('reads stamps with 0 to 3 fraction digits, sorted by time', () {
      final lines = parseLrc(
        '[ti:Song]\n'
        '[ar:Someone]\n'
        '[00:12.5]Half\n'
        '[00:01]Whole\n'
        '[00:03.05]Hundredths\n'
        '[01:02.345]Milliseconds\n',
      );
      expect(lines, [
        (time: ms(1000), text: 'Whole'),
        (time: ms(3050), text: 'Hundredths'),
        (time: ms(12500), text: 'Half'),
        (time: ms(62345), text: 'Milliseconds'),
      ]);
    });

    test('lists a line once for each of its stamps', () {
      final lines = parseLrc('[00:10.00][00:30.00]Chorus\n[00:20.00]Verse');
      expect(lines.map((l) => (l.time.inSeconds, l.text)), [
        (10, 'Chorus'),
        (20, 'Verse'),
        (30, 'Chorus'),
      ]);
    });

    test('a positive offset shows lines sooner, never before zero', () {
      final lines = parseLrc('[offset:+500]\n[00:00.20]A\n[00:02.00]B');
      expect(lines.map((l) => l.time), [Duration.zero, ms(1500)]);
      final later = parseLrc('[offset:-250]\n[00:02.00]B');
      expect(later.single.time, ms(2250));
    });

    test('skips malformed lines and keeps the rest', () {
      final lines = parseLrc(
        'no stamp here\n'
        '[aa:bb]Broken\n'
        '[00:75.00]Bad seconds\n'
        '[00:05.00]Good\n'
        '[00:06.00\n'
        '\n'
        '[00:07.00]',
      );
      expect(lines, [
        (time: ms(5000), text: 'Good'),
        (time: ms(7000), text: ''),
      ]);
    });

    test('reads hours, colon fractions, CRLF and enhanced word stamps', () {
      final lines = parseLrc(
        '[1:00:00.00]Late\r\n'
        '[00:04:50]Colon\r\n'
        '[00:09.00]<00:09.00>Word <00:09.50>by  <00:10.00>word\r\n',
      );
      expect(lines, [
        (time: ms(4500), text: 'Colon'),
        (time: ms(9000), text: 'Word by word'),
        (time: ms(3600000), text: 'Late'),
      ]);
    });

    test('runs on an isolate', () async {
      final lines = await parseLrcInIsolate('[00:01.00]One');
      expect(lines.single.text, 'One');
    });
  });

  test('isLrc tells LRC from plain lyrics', () {
    expect(isLrc('[ar:X]\n[00:01.00]Hi'), isTrue);
    expect(isLrc('Just words\nNo stamps'), isFalse);
    expect(isLrc('[ar:X]\n[ti:Y]'), isFalse);
  });

  test('lineAt finds the line showing at a position', () {
    final lines = parseLrc('[00:01.00]A\n[00:02.00]B\n[00:04.00]C');
    expect(lineAt(lines, Duration.zero), -1);
    expect(lineAt(lines, ms(1000)), 0);
    expect(lineAt(lines, ms(3999)), 1);
    expect(lineAt(lines, ms(60000)), 2);
    expect(lineAt(const [], ms(1)), -1);
  });

  test('decodeLyricsFile reads UTF-8, UTF-16 and Latin-1', () {
    const text = '[00:01.00]Déjà vu';
    expect(decodeLyricsFile(utf8.encode(text)), text);
    expect(decodeLyricsFile([0xEF, 0xBB, 0xBF, ...utf8.encode(text)]), text);
    expect(decodeLyricsFile(latin1.encode(text)), text);
    final le = [0xFF, 0xFE];
    for (final u in text.codeUnits) {
      le.addAll([u & 0xFF, u >> 8]);
    }
    expect(decodeLyricsFile(le), text);
  });
}
