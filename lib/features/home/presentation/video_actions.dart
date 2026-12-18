import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/application/recent_groups.dart';
import 'package:lume/features/home/presentation/video_labels.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/media_history_service.dart';
import 'package:material_ui/material_ui.dart';

/// What a click on a played video does: plays it, or says the file is
/// gone and offers to take it off.
void playRecentVideo(BuildContext context, WidgetRef ref, RecentVideo video) {
  if (video.missing) {
    explainMissingVideo(context, ref, video);
  } else {
    unawaited(openDroppedFiles(context, ref, [video.path]));
  }
}

/// A missing file can't play: say so, and offer to take it off Recent.
void explainMissingVideo(
  BuildContext context,
  WidgetRef ref,
  RecentVideo video,
) {
  final l10n = AppLocalizations.of(context);
  unawaited(
    showToast(
      context,
      l10n.recentMissingToast(video.displayTitle),
      actions: [
        (
          label: l10n.recentRemoveShort,
          onPressed: () => unawaited(
            ref.read(recentControllerProvider.notifier).remove(video.mediaKey),
          ),
        ),
      ],
    ),
  );
}

/// The menu on a video, from right-click or its ⋯ button (V-05): how to
/// play it, its watched state, taking it off, and the file. A library
/// video that was never played is not [inHistory], so it has nothing to
/// take off (V-07).
List<LumeMenuEntry> videoActions(
  BuildContext context,
  WidgetRef ref,
  RecentVideo video, {
  bool inHistory = true,
}) {
  final l10n = AppLocalizations.of(context);
  // Read when an item is picked: on a library page nothing else keeps the
  // Recent controller alive between building the menu and the click.
  RecentController controller() => ref.read(recentControllerProvider.notifier);
  final resumeAt = video.missing || video.completed ? null : video.resumeAt;
  return [
    if (!video.missing) ...[
      if (resumeAt != null) ...[
        LumeMenuItem(
          id: 'video-resume',
          label: l10n.videoResumeFrom(formatPlaybackTime(resumeAt)),
          onSelected: () => _play(context, ref, video, fromStart: false),
        ),
        LumeMenuItem(
          id: 'video-from-start',
          label: l10n.videoPlayFromStart,
          onSelected: () => _play(context, ref, video, fromStart: true),
        ),
      ] else
        LumeMenuItem(
          id: 'video-play',
          label: l10n.videoPlay,
          onSelected: () => _play(context, ref, video, fromStart: true),
        ),
      const LumeMenuDivider(),
    ],
    if (video.completed)
      LumeMenuItem(
        id: 'video-unwatched',
        label: l10n.videoMarkUnwatched,
        onSelected: () =>
            unawaited(controller().markWatched(video.mediaKey, watched: false)),
      )
    else
      LumeMenuItem(
        id: 'video-watched',
        label: l10n.videoMarkWatched,
        onSelected: () => unawaited(
          controller().markWatched(
            video.mediaKey,
            watched: true,
            path: video.path,
            size: video.size,
          ),
        ),
      ),
    if (inContinueWatching(video))
      LumeMenuItem(
        id: 'video-hide-continue',
        label: l10n.videoRemoveContinue,
        onSelected: () =>
            unawaited(controller().hideFromContinue(video.mediaKey)),
      ),
    if (inHistory)
      LumeMenuItem(
        id: 'video-remove',
        label: l10n.recentRemove,
        onSelected: () => unawaited(controller().remove(video.mediaKey)),
      ),
    const LumeMenuDivider(),
    if (video.missing)
      LumeMenuItem(
        id: 'video-locate',
        label: l10n.videoLocate,
        onSelected: () => unawaited(_locate(context, ref, video)),
      )
    else
      LumeMenuItem(
        id: 'video-show-in-folder',
        label: l10n.recentShowInFolder,
        onSelected: () => unawaited(_showInFolder(context, ref, video)),
      ),
    LumeMenuItem(
      id: 'video-details',
      label: l10n.videoDetails,
      onSelected: () => unawaited(showVideoDetails(context, video)),
    ),
  ];
}

void _play(
  BuildContext context,
  WidgetRef ref,
  RecentVideo video, {
  required bool fromStart,
}) {
  ref
      .read(watchSessionProvider.notifier)
      .startNext(video.path, fromStart: fromStart);
  unawaited(openDroppedFiles(context, ref, [video.path]));
}

Future<void> _showInFolder(
  BuildContext context,
  WidgetRef ref,
  RecentVideo video,
) async {
  final l10n = AppLocalizations.of(context);
  final shown = await ref
      .read(recentControllerProvider.notifier)
      .showInFolder(video.path);
  if (!shown && context.mounted) {
    unawaited(showToast(context, l10n.recentRevealFailed));
  }
}

/// Asks where a moved video is now. The same video (same media key)
/// opens from there and keeps its place; any other file is turned down.
Future<void> _locate(
  BuildContext context,
  WidgetRef ref,
  RecentVideo video,
) async {
  final l10n = AppLocalizations.of(context);
  final List<String> picked;
  try {
    picked = await ref
        .read(filePickerProvider)
        .pickVideos(label: l10n.openFileFilterVideos);
  } on Object {
    return;
  }
  if (picked.isEmpty) return;
  final path = picked.first;
  final String key;
  try {
    key = await ref.read(mediaKeyHasherProvider)(path);
  } on Object {
    return;
  }
  if (!context.mounted) return;
  if (key != video.mediaKey) {
    unawaited(showToast(context, l10n.videoLocateWrong(video.displayTitle)));
    return;
  }
  // Opening registers the new path under the same key (docs/03).
  unawaited(openDroppedFiles(context, ref, [path]));
}

/// A dialog with where the file is, its size and length, and how much
/// of it was watched and when.
Future<void> showVideoDetails(BuildContext context, RecentVideo video) =>
    showDialog<void>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        final lume = context.lume;
        final unknown = l10n.videoDetailsUnknown;
        final rows = <(String, String)>[
          (l10n.videoDetailsLocation, video.path),
          (l10n.videoDetailsSize, videoSize(l10n, video.size) ?? unknown),
          (
            l10n.videoDetailsLength,
            videoLength(l10n, video.duration) ?? unknown,
          ),
          (l10n.videoDetailsProgress, videoProgress(l10n, video)),
          (
            l10n.videoDetailsLastWatched,
            switch (video.lastPlayed) {
              final at? => lastWatchedLabel(context, at),
              null => unknown,
            },
          ),
        ];
        return AlertDialog(
          key: const Key('video-details'),
          backgroundColor: lume.panel,
          title: Text(
            video.displayTitle,
            style: LumeType.title.copyWith(color: lume.textPrimary),
          ),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (label, value) in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: LumeSpacing.sm),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: LumeHistory.detailsLabelWidth,
                          child: Text(
                            label,
                            style: LumeType.body.copyWith(
                              color: lume.textSecondary,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SelectableText(
                                value,
                                style: LumeType.body.copyWith(
                                  color: lume.textPrimary,
                                ),
                              ),
                              // The path is where it was, not where it is.
                              if (video.missing && value == video.path)
                                Text(
                                  l10n.recentMissing,
                                  style: LumeType.caption.copyWith(
                                    color: lume.textTertiary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              key: const Key('video-details-close'),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                l10n.videoDetailsClose,
                style: LumeType.bodyStrong.copyWith(color: lume.textPrimary),
              ),
            ),
          ],
        );
      },
    );
