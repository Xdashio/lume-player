import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/library_cards.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/playlists/presentation/playlist_dialogs.dart';
import 'package:lume/features/playlists/presentation/playlist_menu.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// The Playlists tab of Music (docs/07 · Playlists): "New playlist" and
/// "Import .m3u" over a grid of playlists, each with its cover mosaic
/// (UX-09), opening its page.
class PlaylistsTab extends ConsumerWidget {
  const PlaylistsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists = ref.watch(playlistListProvider).value;
    if (playlists == null) return const SizedBox.shrink();
    if (playlists.isEmpty) {
      return MusicEmptyState(
        title: l10n.musicNoPlaylists,
        body: l10n.musicNoPlaylistsBody,
        actions: _actions(context, ref),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (final (index, action) in _actions(context, ref).indexed) ...[
              if (index > 0) const SizedBox(width: LumeSpacing.md),
              action,
            ],
          ],
        ),
        const SizedBox(height: LumeSpacing.xl),
        Expanded(
          child: CardGrid(
            storageKey: 'playlists',
            padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
            count: playlists.length,
            item: (context, index) => _PlaylistCard(
              key: ValueKey(playlists[index].id),
              playlist: playlists[index],
            ),
          ),
        ),
      ],
    );
  }
}

/// New playlist and Import .m3u, as real buttons (UX-09).
List<Widget> _actions(BuildContext context, WidgetRef ref) {
  final l10n = AppLocalizations.of(context);
  return [
    FilledButton.icon(
      key: const Key('playlists-new'),
      onPressed: () => unawaited(_newPlaylist(context, ref)),
      icon: const Icon(LumeIcons.plus, size: 18),
      label: Text(l10n.musicNewPlaylist),
    ),
    OutlinedButton.icon(
      key: const Key('playlists-import'),
      onPressed: () => unawaited(_import(context, ref)),
      icon: const Icon(LumeIcons.download, size: 18),
      label: Text(l10n.musicImportM3u),
    ),
  ];
}

/// Makes a playlist and opens it, ready to fill.
Future<void> _newPlaylist(BuildContext context, WidgetRef ref) async {
  final created = await createPlaylistFlow(context, ref);
  if (created != null && context.mounted) {
    unawaited(context.push('/music/playlist/${created.id}'));
  }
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

/// A playlist in the grid: its cover mosaic, name, song count and
/// length, with its menu beside the name.
class _PlaylistCard extends ConsumerWidget {
  const _PlaylistCard({required this.playlist, super.key});

  final PlaylistSummary playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final facts = [
      l10n.musicSongCount(playlist.trackCount),
      trackLength(playlist.durationMs),
    ].join(' · ');
    return LibraryCard(
      label: '${playlist.name}, $facts',
      onTap: () => unawaited(context.push('/music/playlist/${playlist.id}')),
      playLabel: l10n.musicPlayPlaylist(playlist.name),
      onPlay: playlist.trackCount == 0
          ? null
          : () async {
              final items = await ref
                  .read(appDatabaseProvider)
                  .playlistDao
                  .watchPlaylistTracks(playlist.id)
                  .first;
              if (items.isEmpty) return;
              await ref.read(musicPlaybackProvider.notifier).play([
                for (final item in items) item.track,
              ]);
            },
      art: (size) => CoverMosaic(
        artHashes: playlist.artHashes,
        size: size,
        radius: LumeRadius.md,
        fallback: PlaceholderArt(
          seed: albumArtSeed(playlist.name, ''),
          size: size,
        ),
      ),
      title: playlist.name,
      subtitle: facts,
      trailing: PlaylistMenuButton(id: playlist.id, name: playlist.name),
    );
  }
}
