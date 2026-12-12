import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/main.dart';
import 'package:path/path.dart' as p;

void main() {
  test('file arguments become absolute paths; flags are dropped', () {
    final files = filesFromArgs(['film.mkv', '--verbose', '', '/abs/b.mp4']);

    expect(files, [p.join(Directory.current.path, 'film.mkv'), '/abs/b.mp4']);
  });
}
