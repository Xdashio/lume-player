import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/media_files.dart';
import 'package:path/path.dart' as p;

void main() {
  test('every docs/09 video extension is a video, any case', () {
    for (final ext in videoExtensions) {
      expect(mediaKindOf('/films/a.$ext'), MediaKind.video, reason: ext);
      expect(
        mediaKindOf('/films/A.${ext.toUpperCase()}'),
        MediaKind.video,
        reason: ext,
      );
    }
  });

  test('subtitles and other files', () {
    for (final ext in subtitleExtensions) {
      expect(mediaKindOf('/films/a.$ext'), MediaKind.subtitle, reason: ext);
    }
    expect(mediaKindOf('/music/a.mp3'), MediaKind.other);
    expect(mediaKindOf('/notes/readme'), MediaKind.other);
    expect(mediaKindOf('/films/archive.mkv.zip'), MediaKind.other);
  });

  group('localPath', () {
    test('Windows paths from media_kit get backslashes', () {
      expect(
        localPath('C:/films/a.mkv', context: p.windows),
        r'C:\films\a.mkv',
      );
      expect(
        localPath(r'\\nas\share/films/a.mkv', context: p.windows),
        r'\\nas\share\films\a.mkv',
      );
    });

    test('POSIX paths are kept', () {
      expect(localPath('/films/a.mkv', context: p.posix), '/films/a.mkv');
    });

    test('URLs are kept as-is', () {
      expect(
        localPath('https://example.com/a.mkv', context: p.windows),
        'https://example.com/a.mkv',
      );
    });
  });
}
