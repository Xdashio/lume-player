import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'video_thumbnails.g.dart';

/// Playback that must run on, with no seek, before Home's thumbnail is
/// taken (V-02), so a resumed video never shows the frame from before
/// the jump landed.
const thumbnailSteady = Duration(seconds: 3);

/// How far playback moves on before a dark or flat frame is retaken.
const thumbnailRetryAfter = Duration(seconds: 30);

/// Frames tried before the last one is kept whatever it looks like.
const thumbnailTries = 3;

/// Where the thumbnail of [mediaKey] is saved. The `-2` names frames
/// taken by the V-02 rules; an older `<key>.jpg` is shown until then.
File thumbnailFile(Directory dir, String mediaKey) =>
    File(p.join(dir.path, '$mediaKey-2.jpg'));

/// The thumbnail from before V-02, replaced on the next watch.
File legacyThumbnailFile(Directory dir, String mediaKey) =>
    File(p.join(dir.path, '$mediaKey.jpg'));

/// The thumbnail to show for [mediaKey]: the V-02 frame, else an older
/// one, else null.
File? existingThumbnail(Directory dir, String mediaKey) {
  final file = thumbnailFile(dir, mediaKey);
  if (file.existsSync()) return file;
  final legacy = legacyThumbnailFile(dir, mediaKey);
  return legacy.existsSync() ? legacy : null;
}

/// Says whether a saved frame is good enough for a thumbnail.
typedef FrameJudge = Future<bool> Function(File frame);

/// The frame judge; tests override it.
@Riverpod(keepAlive: true)
FrameJudge frameJudge(Ref ref) => judgeFrame;

/// Reads [frame] off the main isolate and judges it with
/// [frameLooksGood]. A file that can't be read counts as good: there is
/// nothing better to show.
Future<bool> judgeFrame(File frame) async {
  if (!frame.existsSync()) return true;
  final bytes = await frame.readAsBytes();
  return Isolate.run(() => frameLooksGood(bytes));
}

/// Whether an encoded frame shows something: not near black (a fade or a
/// dark opening) and not one flat colour (a title card's empty field).
bool frameLooksGood(Uint8List bytes) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return true;
  final small = img.copyResize(decoded, width: 64);
  var sum = 0.0;
  var sumSq = 0.0;
  var n = 0;
  for (final pixel in small) {
    final luma =
        0.2126 * pixel.rNormalized +
        0.7152 * pixel.gNormalized +
        0.0722 * pixel.bNormalized;
    sum += luma;
    sumSq += luma * luma;
    n++;
  }
  if (n == 0) return true;
  final mean = sum / n;
  final spread = math.sqrt(math.max(0, sumSq / n - mean * mean));
  return mean >= 0.08 && spread >= 0.04;
}
