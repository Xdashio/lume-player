import 'dart:async';
import 'dart:io';

import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/sync_service.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'subtitle_sync.g.dart';

/// How a sync ended, for the toast (docs/07 — Sync to audio).
@immutable
class SyncReport {
  const SyncReport({required this.mode, this.outcome, this.error});

  final SyncMode mode;
  final SyncOutcome? outcome;
  final LumeError? error;

  bool get succeeded => outcome != null;
}

/// Sync page state: which sync runs now, and how the last one ended.
@immutable
class SubtitleSyncState {
  const SubtitleSyncState({this.running, this.report});

  /// The sync running now, or null when idle.
  final SyncMode? running;

  /// The last finished sync, for its toast. Cancelled syncs leave none.
  final SyncReport? report;
}

/// Folder a video's synced subtitles go to, by media key.
typedef SyncedDir = Future<Directory> Function(String mediaKey);

/// Where synced subtitles are written (tests point it elsewhere).
@Riverpod(keepAlive: true)
SyncedDir syncedDir(Ref ref) => syncedSubtitlesDir;

/// Automatic subtitle sync for the video playing now (P4-06, docs/05 —
/// SyncService flow): Start sync (quick) and Deep sync on the Sync page.
///
/// On success the synced file is loaded and shown, listed in
/// `external_subtitles` (source `synced`), the offset goes back to 0 and
/// the report carries the shift for the toast.
@Riverpod(keepAlive: true)
class SubtitleSync extends _$SubtitleSync {
  SyncJob? _job;

  @override
  SubtitleSyncState build() {
    ref.onDispose(() => _job?.cancel());
    return const SubtitleSyncState();
  }

  /// Syncs the selected subtitle to the audio. Does nothing while a sync
  /// runs.
  Future<void> start(SyncMode mode) async {
    if (state.running != null) return;
    state = SubtitleSyncState(running: mode, report: state.report);

    final prepared = await _prepare();
    if (!ref.mounted) return;
    final String video;
    final String key;
    final SyncInput input;
    final String? language;
    switch (prepared) {
      case Failure(:final error):
        _fail(mode, error);
        return;
      case Success(:final value):
        (video, key, input, language) = value;
    }

    final dir = await ref.read(syncedDirProvider)(key);
    if (!ref.mounted) return;
    // mpv counts audio tracks from 1, ffmpeg from 0: listen to the one
    // that is playing.
    final aid = int.tryParse(
      ref.read(playerControllerProvider).selectedAudioId ?? '',
    );
    final job = _job = ref
        .read(syncServiceProvider)
        .sync(
          video: video,
          input: input,
          mode: mode,
          outDir: dir,
          audioTrack: aid == null || aid < 1 ? null : aid - 1,
        );
    final result = await job.result;
    _job = null;
    if (!ref.mounted) return;

    // The video changed while syncing: the file belongs to the old one.
    if (ref.read(playerControllerProvider).media != video) {
      state = SubtitleSyncState(report: state.report);
      return;
    }
    switch (result) {
      case Failure(:final error):
        if (error.code == LumeErrorCode.cancelled) {
          state = SubtitleSyncState(report: state.report);
        } else {
          _fail(mode, error);
        }
      case Success(:final value):
        await ref
            .read(watchSessionProvider.notifier)
            .addSubtitleFile(value.path, source: 'synced', language: language);
        await ref.read(playerControllerProvider.notifier).setSubtitleDelay(0);
        await ref.read(watchSessionProvider.notifier).rememberSubtitleDelay();
        if (!ref.mounted) return;
        state = SubtitleSyncState(
          report: SyncReport(mode: mode, outcome: value),
        );
    }
  }

  /// Stops the sync running now (the spinner's Cancel).
  void cancel() => _job?.cancel();

  /// Records a failed sync for its toast.
  void _fail(SyncMode mode, LumeError error) {
    state = SubtitleSyncState(
      report: SyncReport(mode: mode, error: error),
    );
  }

  /// The video, its media key, the subtitles to sync and their language.
  Future<Result<(String, String, SyncInput, String?), LumeError>>
  _prepare() async {
    final player = ref.read(playerControllerProvider);
    final video = player.media;
    final sid = int.tryParse(player.selectedSubtitleId ?? '');
    if (video == null || sid == null) return _noSubtitle;
    final track = player.tracks.subtitle
        .where((t) => t.id == '$sid')
        .firstOrNull;

    final source = await ref.read(playerServiceProvider).subtitleSource(sid);
    if (source == null) return _noSubtitle;
    if (source.image || (track?.image ?? false)) {
      return const Result.failure(
        LumeError(
          code: LumeErrorCode.unsupportedFormat,
          message: "Image subtitles can't be synced automatically.",
        ),
      );
    }
    final SyncInput input;
    if (source.external && source.file != null) {
      input = SyncFile(source.file!);
    } else if (!source.external && source.ffIndex != null) {
      input = SyncEmbedded(source.ffIndex!);
    } else {
      return _noSubtitle;
    }

    final current = ref.read(watchSessionProvider.notifier).current;
    var key = current?.path == video ? current?.key : null;
    if (key == null) {
      try {
        key = await ref.read(mediaKeyHasherProvider)(video);
      } on Object catch (e) {
        return Result.failure(
          LumeError(
            code: LumeErrorCode.fileNotFound,
            message: 'The video could not be read.',
            cause: e,
          ),
        );
      }
    }
    return Result.success((video, key, input, track?.language));
  }

  static const Result<Never, LumeError> _noSubtitle = Result.failure(
    LumeError(
      code: LumeErrorCode.noSubtitleSelected,
      message: 'No subtitle is selected.',
    ),
  );
}
