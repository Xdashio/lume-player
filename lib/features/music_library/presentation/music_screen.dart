import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/empty_state.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_mark.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/lume_select.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/application/songs_table.dart';
import 'package:lume/features/music_library/presentation/library_cards.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/features/now_playing/application/right_panel.dart';
import 'package:lume/features/playlists/presentation/playlists_tab.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/library_service.dart';
import 'package:material_ui/material_ui.dart';

/// Music (docs/07 — Music): Songs, Albums, Artists and Playlists tabs
/// under a header with scan progress. Add folder lives in Settings >
/// Library and on the first-run screen (UX-06). With no folders
/// yet it is the "Add your music folder" first-run screen. The tabs fill
/// in while a scan runs.
class MusicScreen extends ConsumerStatefulWidget {
  /// Creates the Music screen.
  const MusicScreen({super.key});

  @override
  ConsumerState<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends ConsumerState<MusicScreen> {
  @override
  Widget build(BuildContext context) {
    final folders = ref.watch(libraryFolderListProvider);
    final hasFolders = folders.value?.isNotEmpty ?? false;
    final Widget body;
    if (!folders.hasValue) {
      body = const SizedBox.shrink();
    } else if (!hasFolders) {
      body = const _FirstRun();
    } else {
      body = const _Tabs();
    }
    // Holds focus so the music keys work before anything is clicked.
    // Search lives in the command palette (Ctrl+K or Ctrl+F, D-06).
    return Focus(
      autofocus: true,
      child: Scaffold(
        body: PageFrame(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(showAdd: hasFolders),
              const SizedBox(height: LumeLayout.headerGap),
              Expanded(child: body),
            ],
          ),
        ),
      ),
    );
  }
}

/// Picks a folder and adds it; says so when it fails.
Future<void> addFolder(BuildContext context, WidgetRef ref) async {
  final message = AppLocalizations.of(context).musicFolderFailed;
  final outcome = await ref.read(libraryActionsProvider.notifier).addFolder();
  if (outcome == AddFolderOutcome.failed && context.mounted) {
    unawaited(showToast(context, message));
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.showAdd});

  final bool showAdd;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // With a folder, the title names the section the sidebar picked.
    return PageHeader(
      title: !showAdd
          ? l10n.navMusic
          : switch (ref.watch(musicTabProvider)) {
              1 => l10n.musicTabAlbums,
              2 => l10n.musicTabArtists,
              3 => l10n.musicTabPlaylists,
              _ => l10n.musicTabSongs,
            },
      actions: [
        const ScanStatus(),
        const SizedBox(width: LumeSpacing.md),
        IconButton(
          tooltip: l10n.queueOpen,
          color: context.lume.textSecondary,
          icon: const Icon(LumeIcons.listMusic, size: 20),
          onPressed: () => openQueue(context, ref),
        ),
      ],
    );
  }
}

/// "Scanning 1,240 / 5,800" with a bar, while the library is scanned.
class ScanStatus extends ConsumerWidget {
  const ScanStatus({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(libraryScanProgressProvider).value;
    if (progress == null || !progress.running) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final total = progress.total;
    return SizedBox(
      width: LumeSizes.scanStatusWidth,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            total > 0
                ? l10n.musicScanning(progress.scanned, total)
                : l10n.musicScanStarting,
            style: LumeType.caption.copyWith(color: context.lume.textSecondary),
          ),
          const SizedBox(height: LumeSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(LumeRadius.pill),
            child: LinearProgressIndicator(
              value: total > 0 ? progress.scanned / total : null,
              minHeight: 3,
              color: context.lume.accent,
              backgroundColor: context.lume.progressTrack,
            ),
          ),
        ],
      ),
    );
  }
}

class _FirstRun extends ConsumerWidget {
  const _FirstRun();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return MusicEmptyState(
      graphic: const LumeMark.glyph(size: LumeSizes.emptyMark),
      title: l10n.musicEmptyTitle,
      body: l10n.musicEmptyBody,
      actions: [
        FilledButton(
          onPressed: () => addFolder(context, ref),
          child: Text(l10n.musicAddFolder),
        ),
      ],
    );
  }
}

/// The empty-state layout, shared with the rest of the app (P8-06).
typedef MusicEmptyState = EmptyState;

/// The Music section the sidebar picked: Songs, Albums, Artists or
/// Playlists (D-04; the tabs moved into the sidebar).
class _Tabs extends ConsumerWidget {
  const _Tabs();

  @override
  Widget build(BuildContext context, WidgetRef ref) => KeyedSubtree(
    key: const Key('music-section'),
    child: switch (ref.watch(musicTabProvider)) {
      1 => const _AlbumsTab(),
      2 => const _ArtistsTab(),
      3 => const PlaylistsTab(),
      _ => const _SongsTab(),
    },
  );
}

/// What a tab shows before it has anything: a note while the first scan
/// runs, or that nothing was found.
class _NothingYet extends ConsumerWidget {
  const _NothingYet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final scanning =
        ref.watch(libraryScanProgressProvider).value?.running ?? true;
    return MusicEmptyState(
      title: scanning ? l10n.musicNoSongsYet : l10n.musicNothingFound,
    );
  }
}

class _SongsTab extends ConsumerWidget {
  const _SongsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(librarySongsProvider).value;
    if (songs == null) return const SizedBox.shrink();
    if (songs.isEmpty) return const _NothingYet();
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = fitSongsTable(
          ref.watch(songsTableProvider),
          constraints.maxWidth,
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _SongsBar(songs: songs, compact: layout.compact),
            const SizedBox(height: LumeSpacing.md),
            SongsHeader(layout: layout),
            Divider(height: 1, color: context.lume.divider),
            Expanded(
              child: _SongList(songs: songs, layout: layout),
            ),
          ],
        );
      },
    );
  }
}

class _SongList extends ConsumerWidget {
  const _SongList({required this.songs, required this.layout});

  final List<Track> songs;
  final SongsTableLayout layout;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final table = layout;
    // A fixed row height keeps long libraries cheap to scroll.
    return ListView.builder(
      key: const PageStorageKey('songs'),
      padding: const EdgeInsets.only(
        top: LumeSpacing.sm,
        bottom: LumeSpacing.xxl,
      ),
      itemExtent: table.compact
          ? LumeSongsTable.rowCompact
          : LumeSongsTable.rowComfortable,
      itemCount: songs.length,
      itemBuilder: (context, index) => TrackRow(
        key: ValueKey(songs[index].id),
        track: songs[index],
        number: index + 1,
        table: table,
        inList: (key: 'songs', tracks: songs, index: index),
        onPlay: () => unawaited(
          ref.read(musicPlaybackProvider.notifier).play(songs, index: index),
        ),
      ),
    );
  }
}

/// Column headings over the Songs table (D-09): # · Title · Artist ·
/// Album · length. A heading sorts when clicked (again flips it); the
/// edge left of Artist and of Album drags to resize that column. Date
/// added and the row density are in the bar's View options (UX-06).
class SongsHeader extends ConsumerStatefulWidget {
  const SongsHeader({required this.layout, super.key});

  /// The widths to draw, fitted to the window (see [fitSongsTable]).
  final SongsTableLayout layout;

  @override
  ConsumerState<SongsHeader> createState() => _SongsHeaderState();
}

class _SongsHeaderState extends ConsumerState<SongsHeader> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final order = ref.watch(songOrderControllerProvider);
    final sorter = ref.read(songOrderControllerProvider.notifier);
    final table = widget.layout;
    final saved = ref.watch(songsTableProvider);
    final layout = ref.read(songsTableProvider.notifier);
    final names = {
      SongSort.title: l10n.musicSortTitle,
      SongSort.artist: l10n.musicSortArtist,
      SongSort.album: l10n.musicSortAlbum,
      SongSort.dateAdded: l10n.musicSortDateAdded,
      SongSort.duration: l10n.musicSortDuration,
    };
    final arrow = order.ascending ? LumeIcons.arrowUp : LumeIcons.arrowDown;

    Widget heading(SongSort sort, {bool end = false}) {
      final active = order.by == sort;
      final color = active
          ? context.lume.textPrimary
          : context.lume.textTertiary;
      return Semantics(
        button: true,
        label: names[sort],
        excludeSemantics: true,
        child: FocusRing(
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          child: InkWell(
            key: Key('songs-sort-${sort.name}'),
            onTap: () => sorter.sortBy(sort),
            borderRadius: BorderRadius.circular(LumeRadius.sm),
            child: Row(
              mainAxisAlignment: end
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              children: [
                if (sort == SongSort.duration)
                  Icon(LumeIcons.clock, size: 14, color: color)
                else
                  Flexible(
                    child: Text(
                      names[sort]!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LumeType.caption.copyWith(color: color),
                    ),
                  ),
                if (active) ...[
                  const SizedBox(width: LumeSpacing.xs),
                  Icon(arrow, size: 12, color: color),
                ],
              ],
            ),
          ),
        ),
      );
    }

    // A column with a drag edge on its left: dragging left widens it.
    Widget resizable({
      required String id,
      required double width,
      required ValueChanged<double> onResize,
      required Widget child,
    }) => SizedBox(
      width: width + LumeSpacing.md,
      child: Stack(
        children: [
          Positioned.fill(
            left: LumeSpacing.md,
            child: Align(alignment: Alignment.centerLeft, child: child),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            left: (LumeSpacing.md - LumeSongsTable.resizeHandle) / 2,
            width: LumeSongsTable.resizeHandle,
            child: Semantics(
              label: l10n.songsResizeColumn,
              child: MouseRegion(
                cursor: SystemMouseCursors.resizeColumn,
                child: GestureDetector(
                  key: Key('songs-resize-$id'),
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragUpdate: (d) => onResize(-d.delta.dx),
                  onHorizontalDragEnd: (_) => unawaited(layout.save()),
                  child: Center(
                    child: Container(
                      width: 1,
                      height: 14,
                      color: context.lume.divider,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    return SizedBox(
      height: LumeSizes.minHit,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
        child: Row(
          children: [
            SizedBox(
              width: LumeSizes.trackNumber,
              child: Text(
                '#',
                textAlign: TextAlign.center,
                style: LumeType.caption.copyWith(
                  color: context.lume.textTertiary,
                ),
              ),
            ),
            const SizedBox(width: LumeSpacing.md),
            Expanded(child: heading(SongSort.title)),
            resizable(
              id: 'artist',
              width: table.artist,
              onResize: (dx) => layout.resize(artist: saved.artist + dx),
              child: heading(SongSort.artist),
            ),
            resizable(
              id: 'album',
              width: table.album,
              onResize: (dx) => layout.resize(album: saved.album + dx),
              child: heading(SongSort.album),
            ),
            SizedBox(
              width: LumeSizes.trackDuration,
              child: heading(SongSort.duration, end: true),
            ),
            // Lines up with the rows' menu button.
            const SizedBox(width: LumeSizes.minHit),
          ],
        ),
      ),
    );
  }
}

/// "1 h 12 min" or "41 min": how long a list of songs runs.
String listLength(AppLocalizations l10n, int durationMs) {
  final minutes = (durationMs / Duration.millisecondsPerMinute).round();
  return minutes >= 60
      ? l10n.musicLengthHours(minutes ~/ 60, minutes % 60)
      : l10n.musicLengthMinutes(minutes);
}

/// Over the Songs table (UX-06): Play (amber, D-02) and Shuffle for the
/// whole list, "142 songs · 9 h 12 min", and View options on the right
/// with Date added order and the row density.
class _SongsBar extends ConsumerWidget {
  const _SongsBar({required this.songs, required this.compact});

  final List<Track> songs;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final music = ref.read(musicPlaybackProvider.notifier);
    final order = ref.watch(songOrderControllerProvider);
    final sorter = ref.read(songOrderControllerProvider.notifier);
    final layout = ref.read(songsTableProvider.notifier);
    final total = songs.fold<int>(0, (sum, t) => sum + t.durationMs);
    return Row(
      children: [
        FilledButton.icon(
          key: const Key('songs-play-all'),
          onPressed: () => unawaited(music.play(songs)),
          icon: const Icon(LumeIcons.play, size: 18),
          label: Text(l10n.musicPlay),
          style: FilledButton.styleFrom(
            backgroundColor: context.lume.accent,
            foregroundColor: context.lume.onAccent,
          ),
        ),
        const SizedBox(width: LumeSpacing.md),
        OutlinedButton.icon(
          key: const Key('songs-shuffle'),
          onPressed: () => unawaited(music.play(songs, shuffle: true)),
          icon: const Icon(LumeIcons.shuffle, size: 18),
          label: Text(l10n.musicShuffle),
        ),
        const SizedBox(width: LumeSpacing.lg),
        Expanded(
          child: Text(
            '${l10n.musicSongCount(songs.length)} · '
            '${listLength(l10n, total)}',
            key: const Key('songs-facts'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: LumeType.body.copyWith(color: context.lume.textSecondary),
          ),
        ),
        LumeMenuButton(
          tooltip: l10n.musicViewOptions,
          icon: Icon(
            LumeIcons.slidersHorizontal,
            size: 18,
            color: context.lume.textSecondary,
          ),
          entries: [
            LumeMenuItem(
              id: 'songs-date-added',
              label: l10n.musicSortDateAdded,
              selected: order.by == SongSort.dateAdded,
              onSelected: () => sorter.sortBy(SongSort.dateAdded),
            ),
            const LumeMenuDivider(),
            LumeMenuItem(
              id: 'songs-comfortable',
              label: l10n.songsComfortable,
              selected: !compact,
              onSelected: () => layout.setCompact(compact: false),
            ),
            LumeMenuItem(
              id: 'songs-compact',
              label: l10n.songsCompact,
              selected: compact,
              onSelected: () => layout.setCompact(compact: true),
            ),
          ],
        ),
      ],
    );
  }
}

class _AlbumsTab extends ConsumerWidget {
  const _AlbumsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albums = ref.watch(libraryAlbumsProvider).value;
    if (albums == null) return const SizedBox.shrink();
    if (albums.isEmpty) return const _NothingYet();
    final l10n = AppLocalizations.of(context);
    final sort = ref.watch(albumSortProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.musicAlbumCount(albums.length),
                style: LumeType.body.copyWith(
                  color: context.lume.textSecondary,
                ),
              ),
            ),
            Text(
              l10n.musicSortLabel,
              style: LumeType.body.copyWith(color: context.lume.textSecondary),
            ),
            const SizedBox(width: LumeSpacing.sm),
            LumeSelect<AlbumSort>(
              key: const Key('albums-sort'),
              values: AlbumSort.values,
              label: (sort) => switch (sort) {
                AlbumSort.title => l10n.musicSortName,
                AlbumSort.artist => l10n.musicSortArtist,
                AlbumSort.year => l10n.musicSortYear,
                AlbumSort.recentlyAdded => l10n.musicSortRecentlyAdded,
              },
              selected: sort,
              semanticLabel: l10n.musicSortLabel,
              width: LumeSizes.albumSortSelect,
              onChanged: ref.read(albumSortProvider.notifier).sortBy,
            ),
          ],
        ),
        Expanded(
          child: CardGrid(
            storageKey: 'albums',
            padding: const EdgeInsets.only(
              top: LumeSpacing.lg,
              bottom: LumeSpacing.xxl,
            ),
            count: albums.length,
            item: (context, index) => AlbumCard(album: albums[index]),
          ),
        ),
      ],
    );
  }
}

class _ArtistsTab extends ConsumerWidget {
  const _ArtistsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final artists = ref.watch(libraryArtistsProvider).value;
    if (artists == null) return const SizedBox.shrink();
    if (artists.isEmpty) return const _NothingYet();
    return CardGrid(
      storageKey: 'artists',
      padding: const EdgeInsets.only(
        top: LumeSpacing.lg,
        bottom: LumeSpacing.xxl,
      ),
      count: artists.length,
      item: (context, index) => ArtistCard(artist: artists[index]),
    );
  }
}
