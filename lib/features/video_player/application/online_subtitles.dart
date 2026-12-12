import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/subtitle_service.dart';
import 'package:riverpod/riverpod.dart' show ProviderListenableSelect;
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'online_subtitles.g.dart';

/// Online subtitles for the video playing now (P4-03).
class OnlineSubtitlesState {
  const OnlineSubtitlesState({
    this.path,
    this.loading = false,
    this.search,
    this.error,
  });

  /// The video these results are for.
  final String? path;
  final bool loading;
  final OnlineSearch? search;
  final LumeError? error;
}

/// Searches OpenSubtitles for the video playing and downloads a pick.
/// Results are kept until another video opens.
@Riverpod(keepAlive: true)
class OnlineSubtitles extends _$OnlineSubtitles {
  @override
  OnlineSubtitlesState build() {
    ref.listen<String?>(
      playerControllerProvider.select((PlayerState s) => s.media),
      (_, media) {
        if (media != state.path) state = OnlineSubtitlesState(path: media);
      },
    );
    return OnlineSubtitlesState(path: ref.read(playerControllerProvider).media);
  }

  /// Searches for the video playing, unless results (or a search) for it
  /// are already here. [refresh] searches again (Retry).
  Future<void> search({bool refresh = false}) async {
    final path = state.path;
    if (path == null || state.loading) return;
    if (!refresh && state.search != null) return;
    state = OnlineSubtitlesState(path: path, loading: true);
    final key = await _mediaKey(path);
    if (!ref.mounted || state.path != path) return;
    if (key == null) {
      state = OnlineSubtitlesState(
        path: path,
        error: const LumeError(
          code: LumeErrorCode.fileNotFound,
          message: "Couldn't read the video file.",
        ),
      );
      return;
    }
    final result = await ref
        .read(subtitleServiceProvider)
        .searchOnline(mediaKey: key, path: path, refresh: refresh);
    if (!ref.mounted || state.path != path) return;
    state = switch (result) {
      Success(:final value) => OnlineSubtitlesState(path: path, search: value),
      Failure(:final error) => OnlineSubtitlesState(path: path, error: error),
    };
  }

  /// Downloads [subtitle], loads it onto the video and shows it. The file
  /// is remembered for this video like an uploaded one.
  Future<Result<DownloadedSubtitle, LumeError>> download(
    OsSubtitle subtitle,
  ) async {
    final path = state.path;
    final key = path == null ? null : await _mediaKey(path);
    if (path == null || key == null) {
      return const Result.failure(
        LumeError(code: LumeErrorCode.unknown, message: 'No video is open.'),
      );
    }
    final result = await ref
        .read(subtitleServiceProvider)
        .download(subtitle, mediaKey: key);
    if (!ref.mounted) return result;
    if (result case Success(:final value)
        when ref.read(playerControllerProvider).media == path) {
      await ref
          .read(watchSessionProvider.notifier)
          .addSubtitleFile(
            value.path,
            source: 'opensubtitles',
            language: subtitle.language,
            osFileId: subtitle.fileId,
          );
    }
    return result;
  }

  Future<String?> _mediaKey(String path) async {
    final current = ref.read(watchSessionProvider.notifier).current;
    if (current?.path == path && current?.key != null) return current!.key;
    try {
      return await ref.read(mediaKeyHasherProvider)(path);
    } on Object {
      return null;
    }
  }
}
