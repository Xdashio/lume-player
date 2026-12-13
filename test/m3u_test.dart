import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/playlists/data/m3u.dart';

void main() {
  group('parseM3u', () {
    test('keeps the file lines and drops comments and blanks', () {
      const text =
          '#EXTM3U\r\n'
          '#EXTINF:180,Blue Hour\r\n'
          'a/Blue Hour.mp3\r\n'
          '\r\n'
          '  #EXTALB:Night Lines\n'
          '  b/Amber.flac  \n';
      expect(parseM3u(text), ['a/Blue Hour.mp3', 'b/Amber.flac']);
    });

    test('reads an empty file as no entries', () {
      expect(parseM3u(''), isEmpty);
      expect(parseM3u('#EXTM3U\n'), isEmpty);
    });
  });

  group('resolveM3uEntry', () {
    test('joins a relative entry to the folder of the .m3u', () {
      expect(
        resolveM3uEntry('Ada/Night Lines/1.mp3', baseDir: '/music/lists'),
        '/music/lists/Ada/Night Lines/1.mp3',
      );
      expect(
        resolveM3uEntry('../Ada/1.mp3', baseDir: '/music/lists'),
        '/music/Ada/1.mp3',
      );
    });

    test('reads backslashes in a relative entry on a POSIX folder', () {
      expect(
        resolveM3uEntry(r'Ada\Night Lines\1.mp3', baseDir: '/music'),
        '/music/Ada/Night Lines/1.mp3',
      );
    });

    test('keeps absolute entries as written', () {
      expect(resolveM3uEntry('/srv/a.mp3', baseDir: '/music'), '/srv/a.mp3');
      expect(
        resolveM3uEntry(r'C:\Music\a.mp3', baseDir: '/music'),
        r'C:\Music\a.mp3',
      );
      expect(
        resolveM3uEntry(r'\\nas\share\a.mp3', baseDir: '/music'),
        r'\\nas\share\a.mp3',
      );
    });

    test('joins a relative entry Windows-style on a Windows folder', () {
      expect(
        resolveM3uEntry('Ada/1.mp3', baseDir: r'C:\Music'),
        r'C:\Music\Ada\1.mp3',
      );
      expect(
        resolveM3uEntry(r'..\Other\2.mp3', baseDir: r'C:\Music\Lists'),
        r'C:\Music\Other\2.mp3',
      );
    });
  });

  group('writeM3u', () {
    test('writes a header, EXTINF lines and paths relative to the '
        'folder', () {
      final text = writeM3u(const [
        M3uEntry(
          title: 'Blue Hour',
          durationMs: 180400,
          path: '/music/Ada/1.mp3',
        ),
        M3uEntry(title: 'Far', durationMs: 1000, path: '/elsewhere/2.mp3'),
      ], baseDir: '/music/lists');
      expect(
        text,
        '#EXTM3U\n'
        '#EXTINF:180,Blue Hour\n'
        '../Ada/1.mp3\n'
        '#EXTINF:1,Far\n'
        '../../elsewhere/2.mp3\n',
      );
    });

    test('keeps a title on one line', () {
      final text = writeM3u(const [
        M3uEntry(title: 'Two\nLines', durationMs: 0, path: '/m/a.mp3'),
      ], baseDir: '/m');
      expect(text, contains('#EXTINF:0,Two Lines\na.mp3\n'));
    });

    test('writes Windows paths relative to a Windows folder', () {
      final text = writeM3u(const [
        M3uEntry(title: 'A', durationMs: 0, path: r'C:\Music\Ada\1.mp3'),
      ], baseDir: r'C:\Music\Lists');
      expect(text, contains(r'..\Ada\1.mp3'));
    });

    test('keeps the full path of a song on another drive', () {
      final text = writeM3u(const [
        M3uEntry(title: 'A', durationMs: 0, path: r'D:\Other\1.mp3'),
      ], baseDir: r'C:\Music');
      expect(text, contains(r'D:\Other\1.mp3'));
    });

    test('reads back what it wrote', () {
      const entries = [
        M3uEntry(title: 'A', durationMs: 0, path: '/music/Ada/1.mp3'),
        M3uEntry(title: 'B', durationMs: 0, path: '/music/Bo/2.mp3'),
      ];
      final text = writeM3u(entries, baseDir: '/music/lists');
      expect(
        [
          for (final entry in parseM3u(text))
            resolveM3uEntry(entry, baseDir: '/music/lists'),
        ],
        [for (final e in entries) e.path],
      );
    });
  });

  group('file names', () {
    test('suggestedM3uName makes a safe name with one extension', () {
      expect(suggestedM3uName('Road trip'), 'Road trip.m3u');
      expect(suggestedM3uName('a/b:c?'), 'a_b_c_.m3u');
      expect(suggestedM3uName('Mix.m3u'), 'Mix.m3u');
      expect(suggestedM3uName('  '), 'Playlist.m3u');
    });

    test('withM3uExtension adds .m3u only when missing', () {
      expect(withM3uExtension('/a/Mix'), '/a/Mix.m3u');
      expect(withM3uExtension('/a/Mix.m3u'), '/a/Mix.m3u');
      expect(withM3uExtension('/a/Mix.M3U8'), '/a/Mix.M3U8');
    });
  });
}
