import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/filename_parser.dart';
import 'package:lume/core/media_files.dart';
import 'package:lume/core/natural_sort.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/player_state.dart';
import 'package:path/path.dart' as p;

/// The videos in [path]'s folder, in natural order (`Episode 2` before
/// `Episode 10`). Empty when the folder can't be read.
List<String> folderVideos(String path) {
  final List<FileSystemEntity> entries;
  try {
    entries = Directory(p.dirname(path)).listSync(followLinks: false);
  } on FileSystemException {
    return const [];
  }
  final videos = [
    for (final entry in entries)
      if (entry is File && mediaKindOf(entry.path) == MediaKind.video)
        entry.path,
  ]..sort((a, b) => compareNatural(p.basename(a), p.basename(b)));
  return videos;
}

/// The video after (or with [next] false, before) [path] in its folder,
/// or null at either end.
String? folderNeighbour(String path, {required bool next}) {
  final videos = folderVideos(path);
  final name = p.basename(path);
  final index = videos.indexWhere((v) => p.basename(v) == name);
  if (index < 0) return null;
  final target = index + (next ? 1 : -1);
  return target >= 0 && target < videos.length ? videos[target] : null;
}

/// Whether [path] reads as an episode (`S01E02`, `1x02`, `Show - 02`).
bool isEpisode(String path) => parseFileName(path).episode != null;

/// What N or Shift+N did.
enum FolderStepOutcome {
  /// Opened the next or previous video in the folder (the step's path).
  opened,

  /// Moved within the files that were opened together.
  playlist,

  /// Nothing: no video plays, or it is the last (first) in its folder.
  none,
}

/// The result of [FolderPlaylist.step].
typedef FolderStep = ({FolderStepOutcome outcome, String? path});

/// How long the end screen counts down before the next episode starts
/// by itself (UX-03). Tests set it to zero.
final upNextDelayProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 8),
);

/// A video that played to its end (UX-03), for the end screen.
@immutable
class VideoEnd {
  const VideoEnd({required this.media, this.next, this.startsAt});

  /// The video that ended.
  final String media;

  /// The video after it in its folder, or null at the end of the folder.
  final String? next;

  /// When [next] starts by itself (an episode followed by an episode), or
  /// null when it waits for a press.
  final DateTime? startsAt;

  @override
  bool operator ==(Object other) =>
      other is VideoEnd &&
      other.media == media &&
      other.next == next &&
      other.startsAt == startsAt;

  @override
  int get hashCode => Object.hash(media, next, startsAt);
}

/// Whether the video before (`previous`) and after (`next`) the one that
/// plays can be opened: in the files opened together, else in its folder.
typedef VideoNeighbours = ({bool previous, bool next});

/// See [VideoNeighbours]; both false while no video plays.
final videoNeighboursProvider = Provider<VideoNeighbours>((ref) {
  final player = ref.watch(
    playerControllerProvider.select(
      (s) => (
        media: s.media,
        mode: s.mode,
        index: s.playlistIndex,
        length: s.playlistLength,
      ),
    ),
  );
  final media = player.media;
  if (player.mode != PlaybackMode.video || media == null) {
    return (previous: false, next: false);
  }
  if (player.length > 1) {
    return (previous: player.index > 0, next: player.index + 1 < player.length);
  }
  return (
    previous: folderNeighbour(media, next: false) != null,
    next: folderNeighbour(media, next: true) != null,
  );
});

/// Next and previous video in the same folder (docs/01 V16, docs/08 N).
///
/// When several files were opened together, N and Shift+N move through
/// those, as mpv's playlist does. A video opened alone moves to its
/// neighbours in the folder, in natural order.
///
/// The state is the [VideoEnd] while a video opened alone sits at its end
/// (UX-03): the end screen offers Replay and the next video. An episode
/// followed by an episode counts down and then starts it by itself.
final folderPlaylistProvider = NotifierProvider<FolderPlaylist, VideoEnd?>(
  FolderPlaylist.new,
);

/// See [folderPlaylistProvider].
/// Whether [player] sits at the very end of a video.
@visibleForTesting
bool atEnd(PlayerState player) =>
    player.mode == PlaybackMode.video &&
    player.media != null &&
    player.duration > const Duration(seconds: 1) &&
    player.duration - player.position <= const Duration(milliseconds: 250);

/// How long the player sits at the end before the end screen shows
/// without mpv's own end event.
@visibleForTesting
const atEndWait = Duration(milliseconds: 700);

class FolderPlaylist extends Notifier<VideoEnd?> {
  Timer? _upNext;
  Timer? _atEndCheck;

  @override
  VideoEnd? build() {
    final service = ref.watch(playerServiceProvider);
    final subscription = service.events.listen(_onEvent);
    // Playing again (Replay, a seek and play) or another file ends it.
    ref
      ..listen(playerControllerProvider.select((s) => (s.media, s.playing)), (
        _,
        now,
      ) {
        final end = state;
        if (end != null && (now.$2 || now.$1 != end.media)) _clear();
      })
      // mpv reports no end when a skip lands past it while paused: the
      // picture holds on the last frame. Sitting at the end counts too.
      ..listen(playerControllerProvider.select((s) => (atEnd(s), s.playing)), (
        _,
        now,
      ) {
        _atEndCheck?.cancel();
        if (!now.$1) return;
        _atEndCheck = Timer(atEndWait, () {
          if (!ref.mounted || state != null) return;
          if (atEnd(ref.read(playerControllerProvider))) _onEnded();
        });
      })
      ..onDispose(() {
        _atEndCheck?.cancel();
        _upNext?.cancel();
        unawaited(subscription.cancel());
      });
    return null;
  }

  void _onEvent(EngineEvent event) {
    event.whenOrNullCustom<void>(completed: _onEnded);
  }

  void _clear() {
    _upNext?.cancel();
    _upNext = null;
    state = null;
  }

  /// Opens the next (or previous) video: see [folderPlaylistProvider].
  Future<FolderStep> step({required bool next}) async {
    final player = ref.read(playerControllerProvider);
    final media = player.media;
    if (player.mode != PlaybackMode.video || media == null) {
      return (outcome: FolderStepOutcome.none, path: null);
    }
    if (player.playlistLength > 1) {
      final index = player.playlistIndex;
      final inside = next ? index + 1 < player.playlistLength : index > 0;
      if (!inside) return (outcome: FolderStepOutcome.none, path: null);
      final controller = ref.read(playerControllerProvider.notifier);
      await (next ? controller.next() : controller.previous());
      return (outcome: FolderStepOutcome.playlist, path: null);
    }
    final target = folderNeighbour(media, next: next);
    if (target == null) return (outcome: FolderStepOutcome.none, path: null);
    await ref.read(openFilesControllerProvider.notifier).openPaths([target]);
    return (outcome: FolderStepOutcome.opened, path: target);
  }

  /// A video opened alone ended: show the end screen. When it is an
  /// episode and the next video is one too, that starts after
  /// [upNextDelayProvider]. Files opened together move on in mpv.
  void _onEnded() {
    if (!ref.mounted) return;
    final player = ref.read(playerControllerProvider);
    if (player.playlistLength > 1) return;
    final media = player.media;
    if (player.mode != PlaybackMode.video || media == null) return;
    final next = folderNeighbour(media, next: true);
    final autoplay = next != null && isEpisode(media) && isEpisode(next);
    final delay = ref.read(upNextDelayProvider);
    _upNext?.cancel();
    _upNext = autoplay ? Timer(delay, () => unawaited(playNext())) : null;
    state = VideoEnd(
      media: media,
      next: next,
      startsAt: autoplay ? DateTime.now().add(delay) : null,
    );
  }

  /// End screen: opens the next video now.
  Future<void> playNext() async {
    final next = state?.next;
    _clear();
    if (next == null || !ref.mounted) return;
    await ref.read(openFilesControllerProvider.notifier).openPaths([next]);
  }

  /// End screen: the next episode waits for a press instead.
  void cancelUpNext() {
    final end = state;
    if (end == null || end.startsAt == null) return;
    _upNext?.cancel();
    _upNext = null;
    state = VideoEnd(media: end.media, next: end.next);
  }
}
