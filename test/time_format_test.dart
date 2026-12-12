import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';

void main() {
  group('formatPlaybackTime', () {
    test('m:ss under an hour', () {
      expect(formatPlaybackTime(Duration.zero), '0:00');
      expect(formatPlaybackTime(const Duration(seconds: 7)), '0:07');
      expect(
        formatPlaybackTime(const Duration(minutes: 20, seconds: 32)),
        '20:32',
      );
    });

    test('h:mm:ss from an hour up', () {
      expect(
        formatPlaybackTime(const Duration(hours: 2, minutes: 36, seconds: 31)),
        '2:36:31',
      );
      expect(formatPlaybackTime(const Duration(hours: 1)), '1:00:00');
    });

    test('drops milliseconds and clamps negatives', () {
      expect(formatPlaybackTime(const Duration(milliseconds: 1999)), '0:01');
      expect(formatPlaybackTime(const Duration(seconds: -5)), '0:00');
    });
  });

  test('formatPlaybackProgress joins position and duration', () {
    expect(
      formatPlaybackProgress(
        const Duration(minutes: 20, seconds: 32),
        const Duration(hours: 2, minutes: 36, seconds: 31),
      ),
      '20:32 / 2:36:31',
    );
  });
}
