import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/presentation/track_labels.dart';
import 'package:media_kit/media_kit.dart';

void main() {
  group('audioTrackLabel', () {
    test('language and channel layout', () {
      expect(
        audioTrackLabel(
          const AudioTrack('1', null, 'eng', channels: '7.1', channelscount: 8),
        ),
        'English 7.1',
      );
    });

    test('title in brackets after the language', () {
      expect(
        audioTrackLabel(
          const AudioTrack(
            '2',
            'Commentary',
            'jpn',
            channels: 'stereo',
            channelscount: 2,
          ),
        ),
        'Japanese 2.0 (Commentary)',
      );
    });

    test('unknown layout falls back to the channel count', () {
      expect(
        audioTrackLabel(
          const AudioTrack(
            '1',
            null,
            'en',
            channels: 'unknown6',
            channelscount: 6,
          ),
        ),
        'English 5.1',
      );
    });

    test('no language or title: Track N', () {
      expect(audioTrackLabel(const AudioTrack('2', null, null)), 'Track 2');
    });

    test('title only', () {
      expect(
        audioTrackLabel(const AudioTrack('1', 'Main', 'und', channelscount: 2)),
        'Main 2.0',
      );
    });
  });

  group('subtitleTrackLabel', () {
    test('language', () {
      expect(
        subtitleTrackLabel(const SubtitleTrack('1', null, 'eng')),
        'English',
      );
    });

    test('SDH title', () {
      expect(
        subtitleTrackLabel(const SubtitleTrack('2', 'SDH', 'eng')),
        'English (SDH)',
      );
    });

    test('image subtitles name their format', () {
      expect(
        subtitleTrackLabel(
          const SubtitleTrack('3', null, 'eng', codec: 'hdmv_pgs_subtitle'),
        ),
        '[PGS] English',
      );
    });

    test('external file', () {
      expect(
        subtitleTrackLabel(
          const SubtitleTrack('4', 'movie.en.srt', 'en', uri: true),
        ),
        'English — external',
      );
    });

    test('a sidecar mpv loaded itself counts as external', () {
      expect(
        subtitleTrackLabel(const SubtitleTrack('2', 'bunny.fr.srt', 'fr')),
        'French — external',
      );
      expect(isSubtitleFileName('Movie.ASS'), isTrue);
      expect(isSubtitleFileName('SDH'), isFalse);
      expect(isSubtitleFileName(null), isFalse);
    });

    test('external file with no language uses its name', () {
      expect(
        subtitleTrackLabel(
          const SubtitleTrack('4', 'movie.srt', null, uri: true),
        ),
        'movie.srt — external',
      );
    });

    test('a file loaded by hand takes its language from its name', () {
      expect(
        subtitleTrackLabel(const SubtitleTrack('3', 'talk.es.srt', null)),
        'Spanish — external',
      );
      expect(
        subtitleTrackShortLabel(const SubtitleTrack('3', 'talk.es.srt', null)),
        'Spanish',
      );
      expect(languageFromFileName('movie.pt.forced.srt'), 'Portuguese');
      expect(languageFromFileName('my.movie.srt'), isNull);
      expect(languageFromFileName('SDH'), isNull);
    });
  });

  test('short labels for the panel tiles', () {
    expect(
      audioTrackShortLabel(
        const AudioTrack('2', 'Commentary', 'jpn', channelscount: 2),
      ),
      'Japanese 2.0',
    );
    expect(
      subtitleTrackShortLabel(const SubtitleTrack('2', 'SDH', 'eng')),
      'English',
    );
    expect(
      subtitleTrackShortLabel(
        const SubtitleTrack('3', 'A very long file name.srt', null, uri: true),
      ),
      'From file',
      reason: 'a file name says nothing on a tile (UX-04)',
    );
    expect(
      subtitleTrackShortLabel(
        const SubtitleTrack('4', 'A very long title', null),
      ),
      'A very long t…',
    );
    expect(
      audioTrackShortLabel(const AudioTrack('1', null, null, channelscount: 1)),
      'Track 1 · 1.0',
      reason: 'the layout no longer runs into the number (UX-04)',
    );
  });

  test('languageName', () {
    expect(languageName('fre'), 'French');
    expect(languageName('und'), isNull);
    expect(languageName(null), isNull);
    expect(languageName('xyz'), 'XYZ');
    expect(languageName('English'), 'English');
  });
}
