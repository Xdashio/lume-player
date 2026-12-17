import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/playlists/presentation/playlist_dialogs.dart';
import 'package:lume/features/playlists/presentation/playlist_menu.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The Playlists tab of Music (docs/07 · Playlists): "New playlist" and
/// "Import .m3u" over the list of playlists, each opening its page.
class PlaylistsTab extends ConsumerWidget {
  const PlaylistsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists = ref.watch(playlistListProvider).value;
    if (playlists == null) return const SizedBox.shrink();
    if (playlists.isEmpty) {
      return MusicEmptyState(
        icon: LucideIcons.listMusic,
        title: l10n.musicNoPlaylists,
        body: l10n.musicNoPlaylistsBody,
        action: const _Buttons(),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Align(alignment: Alignment.centerLeft, child: _Buttons()),
        const SizedBox(height: LumeSpacing.md),
        Expanded(
          child: ListView.builder(
            key: const PageStorageKey('playlists'),
            padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
            itemExtent: LumeSizes.trackRow,
            itemCount: playlists.length,
            itemBuilder: (context, index) => _PlaylistRow(
              key: ValueKey(playlists[index].id),
              playlist: playlists[index],
            ),
          ),
        ),
      ],
    );
  }
}

class _Buttons extends ConsumerWidget {
  const _Buttons();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        FilledButton.icon(
          onPressed: () => unawaited(createPlaylistFlow(context, ref)),
          icon: const Icon(LucideIcons.plus, size: 18),
          label: Text(l10n.musicNewPlaylist),
        ),
        const SizedBox(width: LumeSpacing.md),
        OutlinedButton.icon(
          onPressed: () => unawaited(_import(context, ref)),
          icon: const Icon(LucideIcons.fileInput, size: 18),
          label: Text(l10n.musicImportM3u),
        ),
      ],
    );
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final imported = await ref
        .read(playlistActionsProvider.notifier)
        .importFile(label: l10n.musicImportM3u);
    if (!context.mounted) return;
    final message = switch (imported) {
      Success(value: null) => null, // The file dialog was closed.
      Success(value: final done?) => l10n.musicImported(
        done.name,
        done.added,
        done.missing,
      ),
      Failure() => l10n.musicImportFailed,
    };
    if (message != null) unawaited(showToast(context, message));
  }
}

/// Asks for a name and makes a playlist with it. Returns it, or null
/// when the dialog was closed or the playlist couldn't be made (a toast
/// says which).
Future<({int id, String name})?> createPlaylistFlow(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = AppLocalizations.of(context);
  final name = await showPlaylistNameDialog(
    context,
    title: l10n.musicNewPlaylist,
    confirmLabel: l10n.actionCreate,
  );
  if (name == null || !context.mounted) return null;
  final created = await ref.read(playlistActionsProvider.notifier).create(name);
  if (context.mounted) {
    unawaited(
      showToast(
        context,
        created.isSuccess
            ? l10n.musicPlaylistCreated(name)
            : l10n.musicPlaylistFailed,
      ),
    );
  }
  final id = created.valueOrNull;
  return id == null ? null : (id: id, name: name);
}

class _PlaylistRow extends StatefulWidget {
  const _PlaylistRow({required this.playlist, super.key});

  final PlaylistSummary playlist;

  @override
  State<_PlaylistRow> createState() => _PlaylistRowState();
}

class _PlaylistRowState extends State<_PlaylistRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final playlist = widget.playlist;
    final facts = [
      l10n.musicSongCount(playlist.trackCount),
      trackLength(playlist.durationMs),
    ].join(' · ');
    return Semantics(
      label: '${playlist.name}, $facts',
      button: true,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: FocusTapTarget(
          onActivate: () =>
              unawaited(context.push('/music/playlist/${playlist.id}')),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () =>
                unawaited(context.push('/music/playlist/${playlist.id}')),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
              decoration: BoxDecoration(
                color: _hover ? context.lume.controlHover : null,
                borderRadius: BorderRadius.circular(LumeRadius.sm),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: LumeSizes.trackNumber,
                    child: Icon(
                      LucideIcons.listMusic,
                      size: 16,
                      color: context.lume.textSecondary,
                    ),
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  Expanded(
                    child: Text(
                      playlist.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LumeType.body.copyWith(
                        color: context.lume.textPrimary,
                      ),
                    ),
                  ),
                  Text(
                    facts,
                    style: LumeType.caption.copyWith(
                      color: context.lume.textSecondary,
                    ),
                  ),
                  SizedBox(
                    width: LumeSizes.minHit,
                    child: PlaylistMenuButton(
                      id: playlist.id,
                      name: playlist.name,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
