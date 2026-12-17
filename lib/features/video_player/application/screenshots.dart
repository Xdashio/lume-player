import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/pictures_dir.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:path/path.dart' as p;

/// Where S saves screenshots: `<Pictures>/Lume` (docs/02 — Storage).
/// Override in tests.
final screenshotDirProvider = Provider<String>(
  (ref) => p.join(picturesDirectory(), 'Lume'),
);

/// How long to wait for mpv to write the picture.
const screenshotWait = Duration(seconds: 3);

/// `Movie 00-12-34.png`: the video's name and the time in it, so the
/// screenshots of one film sort by time.
String screenshotFileName(String media, Duration position) {
  final name = p.basenameWithoutExtension(media);
  String two(int n) => n.toString().padLeft(2, '0');
  final h = position.inHours;
  final m = position.inMinutes.remainder(60);
  final s = position.inSeconds.remainder(60);
  return '$name ${two(h)}-${two(m)}-${two(s)}.png';
}

/// [name] in [dir], with ` (2)`, ` (3)` … added when it is taken.
String uniquePath(String dir, String name) {
  final base = p.basenameWithoutExtension(name);
  final ext = p.extension(name);
  var path = p.join(dir, name);
  for (var n = 2; File(path).existsSync(); n++) {
    path = p.join(dir, '$base ($n)$ext');
  }
  return path;
}

/// Saves the frame on screen as a PNG (S key, the video's right-click
/// menu; docs/01 V15).
final screenshotTakerProvider = Provider<ScreenshotTaker>(ScreenshotTaker.new);

/// See [screenshotTakerProvider].
class ScreenshotTaker {
  ScreenshotTaker(this._ref);

  final Ref _ref;

  /// Saves the current frame to `<Pictures>/Lume` and returns the file,
  /// or null when no video is loaded or the picture couldn't be written.
  Future<String?> take() async {
    final player = _ref.read(playerControllerProvider);
    final media = player.media;
    if (player.mode != PlaybackMode.video || media == null) return null;
    if (!player.isLoaded) return null;
    try {
      final dir = _ref.read(screenshotDirProvider);
      await Directory(dir).create(recursive: true);
      final path = uniquePath(dir, screenshotFileName(media, player.position));
      await _ref.read(playerControllerProvider.notifier).saveFrame(path);
      // mpv may write the file just after the command returns.
      final deadline = DateTime.now().add(screenshotWait);
      while (!File(path).existsSync()) {
        if (DateTime.now().isAfter(deadline)) return null;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      return path;
    } on Object {
      return null;
    }
  }
}
