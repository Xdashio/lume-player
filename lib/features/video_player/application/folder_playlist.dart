import 'dart:async';
import 'dart:io';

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

/// Next and previous video in the same folder (docs/01 V16, docs/08 N).
///
/// When several files were opened together, N and Shift+N move through
/// those, as mpv's playlist does. A video opened alone moves to its
/// neighbours in the folder, in natural order. At the end of an episode the
/// next episode in the folder starts by itself.
final folderPlaylistProvider = NotifierProvider<FolderPlaylist, void>(
  FolderPlaylist.new,
);

/// See [folderPlaylistProvider].
class FolderPlaylist extends Notifier<void> {
  @override
  void build() {
    final service = ref.watch(playerServiceProvider);
    final subscription = service.events.listen(_onEvent);
    ref.onDispose(() => unawaited(subscription.cancel()));
  }

  void _onEvent(EngineEvent event) {
    event.whenOrNullCustom<void>(completed: () => unawaited(_autoNext()));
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

  /// An episode opened alone ended: start the next one in the folder, if
  /// that is an episode too. Films and other videos stop at the end.
  Future<void> _autoNext() async {
    if (!ref.mounted) return;
    final player = ref.read(playerControllerProvider);
    if (player.playlistLength > 1) return;
    final media = player.media;
    if (player.mode != PlaybackMode.video || media == null) return;
    if (!isEpisode(media)) return;
    final target = folderNeighbour(media, next: true);
    if (target == null || !isEpisode(target)) return;
    await ref.read(openFilesControllerProvider.notifier).openPaths([target]);
  }
}
