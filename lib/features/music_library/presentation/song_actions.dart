import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/playlists/presentation/playlists_tab.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Adds [tracks] to playlist [id] called [name], then says so on a toast
/// with Undo and Open. Shared by the song menu, Now Playing and the queue
/// (UX-07).
Future<void> addSongsToPlaylist(
  BuildContext context,
  WidgetRef ref,
  List<Track> tracks,
  int id,
  String name,
) async {
  final l10n = AppLocalizations.of(context);
  final actions = ref.read(playlistActionsProvider.notifier);
  final added = await actions.addTracks(id, [for (final t in tracks) t.id]);
  if (!context.mounted) return;
  final items = added.valueOrNull;
  if (items == null) {
    unawaited(showToast(context, l10n.musicPlaylistFailed));
    return;
  }
  final router = GoRouter.maybeOf(context);
  unawaited(
    showToast(
      context,
      tracks.length == 1
          ? l10n.musicAddedToPlaylist(tracks.single.title, name)
          : l10n.musicAddedManyToPlaylist(tracks.length, name),
      duration: LumeMotion.toastWithAction,
      actions: [
        (
          label: l10n.toastUndo,
          onPressed: () => unawaited(actions.removeItems(id, items)),
        ),
        if (router != null)
          (
            label: l10n.musicOpenPlaylist,
            onPressed: () => unawaited(router.push('/music/playlist/$id')),
          ),
      ],
    ),
  );
}

/// Puts [tracks] right after the playing song, and says so on a toast
/// unless they started playback. Shared by the song menu and the album
/// menu (UX-08).
Future<void> playSongsNext(
  BuildContext context,
  WidgetRef ref,
  List<Track> tracks,
) async {
  final l10n = AppLocalizations.of(context);
  final first = ref.read(musicPlaybackProvider).current == null;
  await ref.read(musicPlaybackProvider.notifier).playNext(tracks);
  if (first || !context.mounted) return;
  unawaited(
    showToast(
      context,
      tracks.length == 1
          ? l10n.queueAddedNext(tracks.single.title)
          : l10n.queueAddedNextMany(tracks.length),
    ),
  );
}

/// Adds [tracks] to the end of the queue, and says so on a toast unless
/// they started playback.
Future<void> queueSongs(
  BuildContext context,
  WidgetRef ref,
  List<Track> tracks,
) async {
  final l10n = AppLocalizations.of(context);
  final first = ref.read(musicPlaybackProvider).current == null;
  await ref.read(musicPlaybackProvider.notifier).addToQueue(tracks);
  if (first || !context.mounted) return;
  unawaited(
    showToast(
      context,
      tracks.length == 1
          ? l10n.queueAdded(tracks.single.title)
          : l10n.queueAddedMany(tracks.length),
    ),
  );
}

/// Asks for a name, makes a playlist and adds [tracks] to it. Nothing
/// happens when the dialog is closed.
Future<void> addSongsToNewPlaylist(
  BuildContext context,
  WidgetRef ref,
  List<Track> tracks,
) async {
  final created = await createPlaylistFlow(context, ref);
  if (created == null || !context.mounted) return;
  await addSongsToPlaylist(context, ref, tracks, created.id, created.name);
}
