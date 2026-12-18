import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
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
  final controller = ref.read(recentControllerProvider.notifier);
  unawaited(
    showToast(
      context,
      l10n.recentMissingToast(video.displayTitle),
      actions: [
        (
          label: l10n.recentRemoveShort,
          onPressed: () => unawaited(controller.remove(video.mediaKey)),
        ),
      ],
    ),
  );
}

/// The menu on a played video, from right-click or its ⋯ button.
List<LumeMenuEntry> videoActions(
  BuildContext context,
  WidgetRef ref,
  RecentVideo video,
) {
  final l10n = AppLocalizations.of(context);
  final controller = ref.read(recentControllerProvider.notifier);
  return [
    LumeMenuItem(
      label: l10n.recentRemove,
      onSelected: () => unawaited(controller.remove(video.mediaKey)),
    ),
    LumeMenuItem(
      label: l10n.recentShowInFolder,
      onSelected: () => unawaited(_showInFolder(context, ref, video)),
    ),
  ];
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
