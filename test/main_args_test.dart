import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/main.dart';
import 'package:path/path.dart' as p;

void main() {
  test('file arguments become absolute paths; flags are dropped', () {
    final cwd = Directory.current.path;
    final absolute = p.join(p.rootPrefix(cwd), 'abs', 'b.mp4');
    final files = filesFromArgs(['film.mkv', '--verbose', '', absolute]);

    expect(files, [p.join(cwd, 'film.mkv'), absolute]);
  });

  test('relative parts are resolved and separators made native', () {
    final cwd = Directory.current.path;
    final files = filesFromArgs(['sub/../dir/film.mkv']);

    expect(files, [p.join(cwd, 'dir', 'film.mkv')]);
  });
}
