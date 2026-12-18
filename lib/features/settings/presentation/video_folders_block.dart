import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/settings/application/settings_actions.dart'
    show folderExists;
import 'package:lume/features/settings/presentation/confirm_dialog.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/video_library.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Settings → Library → Videos (V-06): the watched video folders, with
/// Add folder, Remove (asked first) and Rescan.
class VideoFoldersBlock extends ConsumerWidget {
  const VideoFoldersBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lume = context.lume;
    final folders = ref.watch(videoFolderListProvider).value ?? const [];
    final scanning = ref.watch(videoScanningProvider).value ?? false;
    final count = ref.watch(videoLibraryProvider).value?.length ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.settingsVideoFolders,
          style: LumeType.bodyStrong.copyWith(color: lume.textPrimary),
        ),
        const SizedBox(height: LumeSpacing.sm),
        if (folders.isEmpty)
          Text(
            l10n.settingsNoVideoFolders,
            style: LumeType.body.copyWith(color: lume.textSecondary),
          )
        else
          for (final folder in folders) _VideoFolderRow(folder: folder),
        const SizedBox(height: LumeSpacing.md),
        Row(
          children: [
            OutlinedButton.icon(
              key: const Key('settings-add-video-folder'),
              onPressed: () => unawaited(_add(context, ref)),
              icon: const Icon(LumeIcons.folderPlus, size: 16),
              label: Text(l10n.musicAddFolder),
            ),
            const SizedBox(width: LumeSpacing.sm),
            OutlinedButton.icon(
              key: const Key('settings-rescan-videos'),
              onPressed: folders.isEmpty || scanning
                  ? null
                  : () => unawaited(
                      ref.read(videoLibraryServiceProvider).scanAll(),
                    ),
              icon: const Icon(LumeIcons.refreshCw, size: 16),
              label: Text(l10n.settingsRescan),
            ),
            const Spacer(),
            if (scanning || folders.isNotEmpty)
              Text(
                scanning
                    ? l10n.settingsVideoScanning
                    : l10n.settingsVideoCount(count),
                key: const Key('settings-video-status'),
                style: LumeType.caption.copyWith(color: lume.textTertiary),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final failed = AppLocalizations.of(context).musicFolderFailed;
    try {
      final path = await ref.read(filePickerProvider).pickFolder();
      if (path == null) return;
      await ref.read(videoLibraryServiceProvider).addFolder(path);
    } on Object {
      if (context.mounted) unawaited(showToast(context, failed));
    }
  }
}

class _VideoFolderRow extends ConsumerWidget {
  const _VideoFolderRow({required this.folder});

  final VideoFolder folder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lume = context.lume;
    final missing = !folderExists(folder.path);
    final name = p.basename(folder.path);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: LumeSpacing.xs),
      child: Row(
        children: [
          Icon(
            missing ? LumeIcons.folderX : LumeIcons.folder,
            size: 18,
            color: missing ? lume.warning : lume.textSecondary,
          ),
          const SizedBox(width: LumeSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  folder.path,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LumeType.body.copyWith(color: lume.textPrimary),
                ),
                if (missing)
                  Text(
                    l10n.settingsFolderMissing,
                    style: LumeType.caption.copyWith(color: lume.warning),
                  ),
              ],
            ),
          ),
          IconButton(
            key: Key('remove-video-folder-${folder.id}'),
            tooltip: l10n.settingsRemoveFolder(name),
            icon: const Icon(LumeIcons.trash2, size: 16),
            color: lume.textSecondary,
            onPressed: () => unawaited(_remove(context, ref, name)),
          ),
        ],
      ),
    );
  }

  Future<void> _remove(BuildContext context, WidgetRef ref, String name) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showSettingsConfirm(
      context,
      title: l10n.settingsRemoveFolderTitle(name),
      body: l10n.settingsRemoveVideoFolderBody,
      confirmLabel: l10n.settingsRemove,
    );
    if (ok ?? false) {
      await ref.read(videoLibraryServiceProvider).removeFolder(folder.id);
    }
  }
}
