import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart'
    show ScanStatus, addFolder;
import 'package:lume/features/settings/application/settings_actions.dart';
import 'package:lume/features/settings/presentation/confirm_dialog.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/features/settings/presentation/video_folders_block.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/library_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// Settings → Library (docs/07): the watched music folders, then the
/// video folders (V-06), each with Add folder, Remove (asked first) and
/// Rescan.
class LibrarySettingsSection extends ConsumerWidget {
  const LibrarySettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final folders = ref.watch(libraryFolderListProvider).value ?? const [];
    final scanning =
        ref.watch(libraryScanProgressProvider).value?.running ?? false;
    return SettingsSection(
      title: l10n.settingsLibrary,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.settingsMusicFolders,
              style: LumeType.bodyStrong.copyWith(
                color: context.lume.textPrimary,
              ),
            ),
            const SizedBox(height: LumeSpacing.sm),
            if (folders.isEmpty)
              Text(
                l10n.settingsNoFolders,
                style: LumeType.body.copyWith(
                  color: context.lume.textSecondary,
                ),
              )
            else
              for (final folder in folders) _FolderRow(folder: folder),
            const SizedBox(height: LumeSpacing.md),
            Row(
              children: [
                OutlinedButton.icon(
                  key: const Key('settings-add-folder'),
                  onPressed: () => unawaited(addFolder(context, ref)),
                  icon: const Icon(LumeIcons.folderPlus, size: 16),
                  label: Text(l10n.musicAddFolder),
                ),
                const SizedBox(width: LumeSpacing.sm),
                OutlinedButton.icon(
                  key: const Key('settings-rescan'),
                  onPressed: folders.isEmpty || scanning
                      ? null
                      : () => unawaited(
                          ref.read(libraryActionsProvider.notifier).rescan(),
                        ),
                  icon: const Icon(LumeIcons.refreshCw, size: 16),
                  label: Text(l10n.settingsRescan),
                ),
                const Spacer(),
                const ScanStatus(),
              ],
            ),
          ],
        ),
        const VideoFoldersBlock(),
      ],
    );
  }
}

class _FolderRow extends ConsumerWidget {
  const _FolderRow({required this.folder});

  final LibraryFolder folder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final missing = !folderExists(folder.path);
    final name = p.basename(folder.path);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: LumeSpacing.xs),
      child: Row(
        children: [
          Icon(
            missing ? LumeIcons.folderX : LumeIcons.folder,
            size: 18,
            color: missing ? context.lume.warning : context.lume.textSecondary,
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
                  style: LumeType.body.copyWith(
                    color: context.lume.textPrimary,
                  ),
                ),
                if (missing)
                  Text(
                    l10n.settingsFolderMissing,
                    style: LumeType.caption.copyWith(
                      color: context.lume.warning,
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            key: Key('remove-folder-${folder.id}'),
            tooltip: l10n.settingsRemoveFolder(name),
            icon: const Icon(LumeIcons.trash2, size: 16),
            color: context.lume.textSecondary,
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
      body: l10n.settingsRemoveFolderBody,
      confirmLabel: l10n.settingsRemove,
    );
    if (ok ?? false) {
      await ref.read(libraryActionsProvider.notifier).removeFolder(folder.id);
    }
  }
}
