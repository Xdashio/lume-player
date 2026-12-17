import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// P9-01: the icon files exported from assets/branding/lume-mark.svg by
/// tools/make_icons.py, and the Linux .desktop entry that points at them.
void main() {
  test('every icon size is exported', () {
    for (final size in [16, 24, 32, 48, 64, 128, 256, 512, 1024]) {
      expect(
        File('assets/branding/icons/lume-$size.png').existsSync(),
        isTrue,
        reason: 'lume-$size.png',
      );
    }
    expect(File('windows/runner/resources/app_icon.ico').existsSync(), isTrue);
    expect(File('assets/branding/lume.icns').existsSync(), isTrue);
  });

  test('the .desktop entry names the app, its icon and file types', () {
    final desktop = File('linux/packaging/io.github.xdashio.lume.desktop')
        .readAsStringSync();
    expect(desktop, contains('Name=Lume Video Player'));
    expect(desktop, contains('Icon=io.github.xdashio.lume'));
    expect(desktop, contains('Exec=lume %F'));
    // A few from each list in docs/09 (File associations).
    for (final type in [
      'video/x-matroska',
      'video/mp4',
      'video/webm',
      'audio/mpeg',
      'audio/flac',
      'audio/ogg',
    ]) {
      expect(desktop, contains('$type;'), reason: type);
    }
  });
}
