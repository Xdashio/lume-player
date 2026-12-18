import 'dart:io';

import 'package:lume/core/errors.dart';
import 'package:lume/core/media_files.dart';
import 'package:lume/core/result.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/open_files/application/loose_tracks.dart';
import 'package:lume/features/open_files/data/file_picker.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/settings_service.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'open_files_controller.g.dart';

/// What an open did.
enum OpenOutcome {
  /// Videos replaced the playlist; the player should be shown.
  video,

  /// Subtitles were added to the playing video.
  subtitle,

  /// Music files replaced the queue and play in the mini bar.
  music,
}

/// The system file dialog. Override with a fake in tests.
@Riverpod(keepAlive: true)
FilePicker filePicker(Ref ref) => const FileSelectorPicker();

/// Turns paths from every source (picker, drop, command line, a second
/// launch) into playback (docs/01 V1, docs/07).
///
/// The state counts the times videos were opened. The app listens to it
/// and shows the player each time it goes up.
@Riverpod(keepAlive: true)
class OpenFilesController extends _$OpenFilesController {
  @override
  int build() => 0;

  /// Opens [paths]: videos replace the playlist; with no video among
  /// them, music files replace the queue (docs/07 — Opening music files),
  /// and with neither, subtitles load onto the playing video.
  ///
  /// Missing files and other file types are skipped. Fails with
  /// [LumeErrorCode.fileNotFound] when nothing exists, and with
  /// [LumeErrorCode.unsupportedFormat] when nothing can be opened.
  Future<Result<OpenOutcome, LumeError>> openPaths(List<String> paths) async {
    final files = [
      for (final path in paths)
        if (FileSystemEntity.isFileSync(path)) path,
    ];
    if (files.isEmpty) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.fileNotFound,
          message: 'No file found in $paths',
        ),
      );
    }

    final player = ref.read(playerControllerProvider.notifier);
    final videos = _ofKind(files, MediaKind.video);
    final subtitles = _ofKind(files, MediaKind.subtitle);

    try {
      if (videos.isNotEmpty) {
        await player.open(videos);
        if (ref.mounted) state++;
        return const Result.success(OpenOutcome.video);
      }
      final songs = [
        for (final file in files)
          if (mediaKindOf(file) == MediaKind.other && isMusicFile(file)) file,
      ];
      if (songs.isNotEmpty) {
        final dao = ref.read(appDatabaseProvider).libraryDao;
        final tracks = await tracksForFiles(dao, songs);
        await ref.read(musicPlaybackProvider.notifier).play(tracks);
        return const Result.success(OpenOutcome.music);
      }
      if (subtitles.isNotEmpty && ref.read(playerControllerProvider).isLoaded) {
        final session = ref.read(watchSessionProvider.notifier);
        for (final subtitle in subtitles) {
          await session.addSubtitleFile(subtitle);
        }
        return const Result.success(OpenOutcome.subtitle);
      }
    } on Object catch (e) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.unknown,
          message: 'Could not open $files',
          cause: e,
        ),
      );
    }

    return Result.failure(
      LumeError(
        code: LumeErrorCode.unsupportedFormat,
        message: 'Nothing to open in $files',
      ),
    );
  }

  /// Shows the file dialog (Ctrl+O) and opens what the user picks.
  ///
  /// [label] names the video filter in the dialog. Succeeds with `null`
  /// when the user cancels.
  Future<Result<OpenOutcome?, LumeError>> pickAndOpen({
    required String label,
  }) async {
    final List<String> paths;
    try {
      paths = await ref.read(filePickerProvider).pickVideos(label: label);
    } on Object catch (e) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.unknown,
          message: 'The file dialog failed',
          cause: e,
        ),
      );
    }
    if (paths.isEmpty) return const Result.success(null);
    final result = await openPaths(paths);
    return switch (result) {
      Success(:final value) => Result.success(value),
      Failure(:final error) => Result.failure(error),
    };
  }

  /// Shows the file dialog for subtitle files (Upload subtitle file) and
  /// loads the pick onto the playing video. Succeeds with `null` when the
  /// user cancels.
  Future<Result<OpenOutcome?, LumeError>> pickSubtitles({
    required String label,
  }) async {
    final List<String> paths;
    try {
      paths = await ref.read(filePickerProvider).pickSubtitles(label: label);
    } on Object catch (e) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.unknown,
          message: 'The file dialog failed',
          cause: e,
        ),
      );
    }
    if (paths.isEmpty) return const Result.success(null);
    final result = await openPaths(paths);
    return switch (result) {
      Success(:final value) => Result.success(value),
      Failure(:final error) => Result.failure(error),
    };
  }

  static List<String> _ofKind(List<String> files, MediaKind kind) => [
    for (final file in files)
      if (mediaKindOf(file) == kind) file,
  ];
}
