import 'dart:io';
import 'dart:typed_data';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lume/services/cover_art.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory dir;
  late String artDir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('lume_cover_');
    artDir = p.join(dir.path, 'art');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  /// A [width] x [height] picture in one colour.
  Uint8List picture(int width, int height, {int red = 200, bool png = false}) {
    final image = img.Image(width: width, height: height)
      ..clear(img.ColorRgb8(red, 40, 90));
    return png ? img.encodePng(image) : img.encodeJpg(image);
  }

  /// A copy of the test tone at [name], with these embedded [pictures].
  String song(String name, {List<Picture> pictures = const []}) {
    final file = File(p.join(dir.path, name));
    file.parent.createSync(recursive: true);
    File('test/fixtures/tone.mp3').copySync(file.path);
    if (pictures.isNotEmpty) {
      updateMetadata(file, (meta) {
        (meta as Mp3Metadata)
          ..pictures = pictures
          ..duration = null;
      });
    }
    return file.path;
  }

  img.Image cached(String hash) =>
      img.decodeJpg(coverFile(artDir, hash).readAsBytesSync())!;

  test('an embedded cover is cached as a 512 px jpg named by its sha1', () {
    final track = song(
      'A/01.mp3',
      pictures: [
        Picture(picture(1200, 800), 'image/jpeg', PictureType.coverFront),
      ],
    );

    final hash = findCover([track], artDir);

    expect(hash, matches(RegExp(r'^[0-9a-f]{40}$')));
    final image = cached(hash!);
    expect(image.width, 512);
    expect(image.height, 341);
  });

  test('the front cover wins over other embedded pictures', () {
    final track = song(
      'A/01.mp3',
      pictures: [
        Picture(picture(64, 64, red: 10), 'image/jpeg', PictureType.coverBack),
        Picture(
          picture(64, 64, red: 250),
          'image/jpeg',
          PictureType.coverFront,
        ),
      ],
    );

    final image = cached(findCover([track], artDir)!);

    expect(image.getPixel(10, 10).r, greaterThan(200));
  });

  test('a small cover is kept at its size, tall ones fit by height', () {
    final small = song(
      'A/01.mp3',
      pictures: [
        Picture(picture(300, 300), 'image/jpeg', PictureType.coverFront),
      ],
    );
    final tall = song(
      'B/01.mp3',
      pictures: [
        Picture(picture(600, 1024, png: true), 'image/png', PictureType.other),
      ],
    );

    expect(cached(findCover([small], artDir)!).width, 300);
    final image = cached(findCover([tall], artDir)!);
    expect((image.width, image.height), (300, 512));
  });

  test('without an embedded picture the folder image is used', () {
    final track = song('A/01.mp3');
    final folder = p.dirname(track);
    File(p.join(folder, 'Folder.JPG')).writeAsBytesSync(picture(64, 64));
    File(p.join(folder, 'cover.png'))
        .writeAsBytesSync(picture(80, 80, png: true));
    File(p.join(folder, 'back.jpg')).writeAsBytesSync(picture(90, 90));

    final image = cached(findCover([track], artDir)!);

    // cover.* ranks above folder.*; other names are ignored.
    expect(image.width, 80);
  });

  test('later tracks are tried when the first has no picture', () {
    final first = song('A/01.mp3');
    final second = song(
      'A/02.mp3',
      pictures: [
        Picture(picture(70, 70), 'image/jpeg', PictureType.coverFront),
      ],
    );

    expect(cached(findCover([first, second], artDir)!).width, 70);
  });

  test('no picture, or one that is not an image, gives no cover', () {
    final track = song('A/01.mp3');
    expect(findCover([track], artDir), isNull);

    File(p.join(p.dirname(track), 'cover.jpg')).writeAsStringSync('nope');
    expect(findCover([track], artDir), isNull);
    expect(Directory(artDir).existsSync(), isFalse);
  });

  test('the same picture in two albums is cached once', () {
    final bytes = picture(100, 100);
    final a = song(
      'A/01.mp3',
      pictures: [Picture(bytes, 'image/jpeg', PictureType.coverFront)],
    );
    final b = song('B/01.mp3');
    File(p.join(p.dirname(b), 'cover.jpg')).writeAsBytesSync(bytes);

    final first = findCover([a], artDir);
    final second = findCover([b], artDir);

    expect(second, first);
    // One cover and its palette (D-14).
    expect(
      Directory(artDir).listSync().map((e) => p.extension(e.path)),
      unorderedEquals(['.jpg', '.palette']),
    );
  });

  test('the isolate version finds the same cover', () async {
    final track = song(
      'A/01.mp3',
      pictures: [
        Picture(picture(64, 64), 'image/jpeg', PictureType.coverFront),
      ],
    );

    expect(
      await findCoverInIsolate([track], artDir),
      findCover([track], artDir),
    );
  });
}
