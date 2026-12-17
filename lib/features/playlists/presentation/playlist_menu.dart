import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/playlists/presentation/playlist_dialogs.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

enum _PlaylistMenuAction { rename, exportM3u, delete }

/// The menu on a playlist: rename it, write it out as an .m3u, delete it
/// (docs/07 · Playlists). [onDeleted] runs once a delete went through,
/// so a page showing that playlist can go back.
class PlaylistMenuButton extends ConsumerWidget {
  const PlaylistMenuButton({
    required this.id,
    required this.name,
    this.onDeleted,
    super.key,
  });

  final int id;
  final String name;
  final VoidCallback? onDeleted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    PopupMenuEntry<_PlaylistMenuAction> item(
      _PlaylistMenuAction action,
      IconData icon,
      String label,
    ) => PopupMenuItem(
      value: action,
      child: Row(
        children: [
          Icon(icon, size: 16, color: context.lume.textSecondary),
          const SizedBox(width: LumeSpacing.sm),
          Text(
            label,
            style: LumeType.body.copyWith(color: context.lume.textPrimary),
          ),
        ],
      ),
    );
    return PopupMenuButton<_PlaylistMenuAction>(
      tooltip: l10n.musicPlaylistMenu,
      padding: EdgeInsets.zero,
      color: context.lume.panel,
      icon: Icon(
        LucideIcons.ellipsis,
        size: 18,
        color: context.lume.textSecondary,
      ),
      onSelected: (action) => unawaited(_handle(context, ref, action)),
      itemBuilder: (context) => [
        item(
          _PlaylistMenuAction.rename,
          LucideIcons.pencil,
          l10n.musicPlaylistRename,
        ),
        item(
          _PlaylistMenuAction.exportM3u,
          LucideIcons.download,
          l10n.musicExportM3u,
        ),
        const PopupMenuDivider(),
        item(
          _PlaylistMenuAction.delete,
          LucideIcons.trash2,
          l10n.musicPlaylistDelete,
        ),
      ],
    );
  }

  Future<void> _handle(
    BuildContext context,
    WidgetRef ref,
    _PlaylistMenuAction action,
  ) async {
    final l10n = AppLocalizations.of(context);
    final actions = ref.read(playlistActionsProvider.notifier);
    switch (action) {
      case _PlaylistMenuAction.rename:
        final typed = await showPlaylistNameDialog(
          context,
          title: l10n.musicPlaylistRename,
          confirmLabel: l10n.actionSave,
          initial: name,
        );
        if (typed == null || !context.mounted) return;
        final renamed = await actions.rename(id, typed);
        if (!context.mounted) return;
        unawaited(
          showToast(
            context,
            renamed.isSuccess
                ? l10n.musicPlaylistRenamed
                : l10n.musicPlaylistFailed,
          ),
        );
      case _PlaylistMenuAction.exportM3u:
        final exported = await actions.exportFile(id);
        if (!context.mounted) return;
        final message = switch (exported) {
          Success(value: null) => null, // The save dialog was closed.
          Success() => l10n.musicExported(name),
          Failure() => l10n.musicExportFailed,
        };
        if (message != null) unawaited(showToast(context, message));
      case _PlaylistMenuAction.delete:
        final confirmed = await showDeletePlaylistDialog(context, name);
        if (confirmed != true || !context.mounted) return;
        final deleted = await actions.delete(id);
        if (!context.mounted) return;
        if (deleted.isFailure) {
          unawaited(showToast(context, l10n.musicPlaylistFailed));
          return;
        }
        unawaited(showToast(context, l10n.musicPlaylistDeleted(name)));
        onDeleted?.call();
    }
  }
}
