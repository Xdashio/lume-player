import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lume/services/video_thumbnails.dart';

void main() {
  List<int> jpg(img.Image image) => img.encodeJpg(image);

  test('a black or flat frame is not good enough; a picture is', () {
    final black = img.Image(width: 160, height: 90);
    final grey = img.Image(width: 160, height: 90)
      ..clear(img.ColorRgb8(128, 128, 128));
    final picture = img.Image(width: 160, height: 90);
    for (final pixel in picture) {
      pixel
        ..r = pixel.x * 255 ~/ 160
        ..g = pixel.y * 255 ~/ 90
        ..b = 90;
    }
    expect(frameLooksGood(img.encodeJpg(black)), isFalse);
    expect(frameLooksGood(img.encodeJpg(grey)), isFalse);
    expect(frameLooksGood(img.encodeJpg(picture)), isTrue);
    expect(jpg(picture), isNotEmpty);
  });

  test('the V-02 frame wins over an older one', () {
    final dir = Directory.systemTemp.createTempSync('lume_thumbs_');
    addTearDown(() => dir.deleteSync(recursive: true));
    expect(existingThumbnail(dir, 'k'), isNull);
    legacyThumbnailFile(dir, 'k').writeAsStringSync('old');
    expect(existingThumbnail(dir, 'k')!.path, endsWith('k.jpg'));
    thumbnailFile(dir, 'k').writeAsStringSync('new');
    expect(existingThumbnail(dir, 'k')!.path, endsWith('k-2.jpg'));
  });

  test('an unreadable file counts as good', () async {
    expect(await judgeFrame(File('/nowhere/frame.jpg')), isTrue);
  });
}
