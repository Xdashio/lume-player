import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/library_cards.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/features/playlists/presentation/playlists_tab.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/library_service.dart';
import 'package:material_ui/material_ui.dart';

/// Ctrl, or ⌘ on macOS, for tooltips that name a shortcut.
String get _mod => defaultTargetPlatform == TargetPlatform.macOS ? '⌘' : 'Ctrl';

/// Music (docs/07 — Music): Songs, Albums, Artists and Playlists tabs
/// under a header with scan progress and Add folder. With no folders
/// yet it is the "Add your music folder" first-run screen. The tabs fill
/// in while a scan runs.
class MusicScreen extends ConsumerStatefulWidget {
  /// Creates the Music screen.
  const MusicScreen({super.key});

  @override
  ConsumerState<MusicScreen> createState() => _MusicScreenState();
}

class _MusicScreenState extends ConsumerState<MusicScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode(debugLabel: 'music search');

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _focusSearch() {
    _searchFocus.requestFocus();
    _search.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _search.text.length,
    );
  }

  @override
  Widget build(BuildContext context) {
    final folders = ref.watch(libraryFolderListProvider);
    final hasFolders = folders.value?.isNotEmpty ?? false;
    final searching = ref.watch(musicSearchProvider).isNotEmpty;
    final Widget body;
    if (!folders.hasValue) {
      body = const SizedBox.shrink();
    } else if (!hasFolders) {
      body = const _FirstRun();
    } else if (searching) {
      body = const _SearchResults();
    } else {
      body = const _Tabs();
    }
    return CallbackShortcuts(
      bindings: {if (hasFolders) searchActivator: _focusSearch},
      // Holds focus so Ctrl+F works before anything is clicked.
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Padding(
            padding: const EdgeInsets.fromLTRB(
              LumeSpacing.xxxl,
              LumeSpacing.xxl,
              LumeSpacing.xxxl,
              0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Header(
                  showAdd: hasFolders,
                  search: hasFolders
                      ? MusicSearchField(
                          controller: _search,
                          focusNode: _searchFocus,
                        )
                      : null,
                ),
                const SizedBox(height: LumeSpacing.lg),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ctrl+F, or ⌘F on macOS: search the music library (docs/08).
SingleActivator get searchActivator => SingleActivator(
  LogicalKeyboardKey.keyF,
  control: defaultTargetPlatform != TargetPlatform.macOS,
  meta: defaultTargetPlatform == TargetPlatform.macOS,
);

/// The search box in the Music header. Typing searches after a short
/// pause; the X or Esc clears it and brings the tabs back.
class MusicSearchField extends ConsumerWidget {
  const MusicSearchField({
    required this.controller,
    required this.focusNode,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final search = ref.read(musicSearchProvider.notifier);
    void clear() {
      controller.clear();
      search.clear();
      focusNode.unfocus();
    }

    return SizedBox(
      width: LumeSizes.musicSearchWidth,
      child: CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): clear},
        child: Tooltip(
          message: l10n.musicSearchTooltip(_mod),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            onChanged: search.type,
            style: LumeType.body.copyWith(color: LumeColors.textPrimary),
            cursorColor: LumeColors.accent,
            decoration: InputDecoration(
              isDense: true,
              hintText: l10n.musicSearchHint,
              // On the tile fill, tertiary falls under 4.5:1.
              hintStyle: LumeType.body.copyWith(
                color: LumeColors.textSecondary,
              ),
              prefixIcon: const Icon(
                LucideIcons.search,
                size: 16,
                color: LumeColors.textSecondary,
              ),
              suffixIcon: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => controller.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: l10n.musicSearchClear,
                        iconSize: 16,
                        color: LumeColors.textSecondary,
                        icon: const Icon(LucideIcons.x),
                        onPressed: clear,
                      ),
              ),
              filled: true,
              fillColor: LumeColors.tile,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: LumeSpacing.sm,
                vertical: LumeSpacing.sm,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(LumeRadius.sm),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(LumeRadius.sm),
                borderSide: const BorderSide(
                  color: LumeColors.accent,
                  width: LumeSizes.focusRing,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Search results in place of the tabs, grouped Songs / Albums / Artists.
/// The last results stay up while the next search runs.
class _SearchResults extends ConsumerWidget {
  const _SearchResults();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final found = ref.watch(musicSearchResultsProvider).value;
    if (found == null) return const SizedBox.shrink();
    if (found.isEmpty) {
      return MusicEmptyState(
        icon: LucideIcons.searchX,
        title: l10n.musicNoResults(ref.watch(musicSearchProvider)),
        body: l10n.musicNoResultsBody,
      );
    }
    return ListView(
      padding: const EdgeInsets.only(
        top: LumeSpacing.md,
        bottom: LumeSpacing.xxl,
      ),
      children: [
        if (found.songs.isNotEmpty) ...[
          SectionTitle(l10n.musicSongsHeading),
          for (final (index, track) in found.songs.indexed)
            TrackRow(
              key: ValueKey(track.id),
              track: track,
              number: index + 1,
              onPlay: () => unawaited(
                ref
                    .read(musicPlaybackProvider.notifier)
                    .play(found.songs, index: index),
              ),
            ),
        ],
        if (found.albums.isNotEmpty) ...[
          const SizedBox(height: LumeSpacing.xxl),
          SectionTitle(l10n.musicAlbumsHeading),
          CardWrap(
            children: [
              for (final album in found.albums) AlbumCard(album: album),
            ],
          ),
        ],
        if (found.artists.isNotEmpty) ...[
          const SizedBox(height: LumeSpacing.xxl),
          SectionTitle(l10n.musicArtistsHeading),
          CardWrap(
            children: [
              for (final artist in found.artists) ArtistCard(artist: artist),
            ],
          ),
        ],
      ],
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
  const _Header({required this.showAdd, this.search});

  final bool showAdd;
  final Widget? search;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: LumeSizes.minHit,
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.navMusic,
              style: LumeType.titleL.copyWith(color: LumeColors.textPrimary),
            ),
          ),
          const ScanStatus(),
          if (search case final search?) ...[
            const SizedBox(width: LumeSpacing.lg),
            search,
          ],
          const SizedBox(width: LumeSpacing.md),
          IconButton(
            tooltip: l10n.queueOpen,
            color: LumeColors.textSecondary,
            icon: const Icon(LucideIcons.listMusic, size: 20),
            onPressed: () => unawaited(context.push('/music/queue')),
          ),
          if (showAdd) ...[
            const SizedBox(width: LumeSpacing.sm),
            TextButton.icon(
              onPressed: () => addFolder(context, ref),
              icon: const Icon(LucideIcons.folderPlus, size: 18),
              label: Text(l10n.musicAddFolder),
              style: TextButton.styleFrom(
                foregroundColor: LumeColors.accent,
                textStyle: LumeType.bodyStrong,
              ),
            ),
          ],
        ],
      ),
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
            style: LumeType.caption.copyWith(color: LumeColors.textSecondary),
          ),
          const SizedBox(height: LumeSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(LumeRadius.pill),
            child: LinearProgressIndicator(
              value: total > 0 ? progress.scanned / total : null,
              minHeight: 3,
              color: LumeColors.accent,
              backgroundColor: LumeColors.progressTrack,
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
      icon: LucideIcons.music,
      title: l10n.musicEmptyTitle,
      body: l10n.musicEmptyBody,
      action: FilledButton.icon(
        onPressed: () => addFolder(context, ref),
        icon: const Icon(LucideIcons.folderPlus, size: 18),
        label: Text(l10n.musicAddFolder),
      ),
    );
  }
}

/// A centred icon, heading, text and button for an empty music view.
class MusicEmptyState extends StatelessWidget {
  const MusicEmptyState({
    required this.icon,
    required this.title,
    this.body,
    this.action,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final body = this.body;
    final action = this.action;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: LumeSizes.emptyIcon, color: LumeColors.textTertiary),
          const SizedBox(height: LumeSpacing.lg),
          Text(
            title,
            textAlign: TextAlign.center,
            style: LumeType.title.copyWith(color: LumeColors.textPrimary),
          ),
          if (body != null) ...[
            const SizedBox(height: LumeSpacing.sm),
            Text(
              body,
              textAlign: TextAlign.center,
              style: LumeType.body.copyWith(color: LumeColors.textSecondary),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: LumeSpacing.xl),
            action,
          ],
        ],
      ),
    );
  }
}

class _Tabs extends ConsumerStatefulWidget {
  const _Tabs();

  @override
  ConsumerState<_Tabs> createState() => _TabsState();
}

class _TabsState extends ConsumerState<_Tabs>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: 4,
    vsync: this,
    initialIndex: ref.read(musicTabProvider),
  )..addListener(_saveTab);

  void _saveTab() => ref.read(musicTabProvider.notifier).select(_tabs.index);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          labelColor: LumeColors.textPrimary,
          unselectedLabelColor: LumeColors.textSecondary,
          labelStyle: LumeType.bodyStrong,
          unselectedLabelStyle: LumeType.body,
          indicatorColor: LumeColors.accent,
          dividerColor: LumeColors.divider,
          tabs: [
            Tab(text: l10n.musicTabSongs),
            Tab(text: l10n.musicTabAlbums),
            Tab(text: l10n.musicTabArtists),
            Tab(text: l10n.musicTabPlaylists),
          ],
        ),
        const SizedBox(height: LumeSpacing.md),
        Expanded(
          child: TabBarView(
            controller: _tabs,
            children: const [
              _SongsTab(),
              _AlbumsTab(),
              _ArtistsTab(),
              PlaylistsTab(),
            ],
          ),
        ),
      ],
    );
  }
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
      icon: LucideIcons.music,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SongsHeader(),
        const Divider(height: 1, color: LumeColors.divider),
        Expanded(child: _SongList(songs: songs)),
      ],
    );
  }
}

class _SongList extends ConsumerWidget {
  const _SongList({required this.songs});

  final List<Track> songs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A fixed row height keeps long libraries cheap to scroll.
    return ListView.builder(
      padding: const EdgeInsets.only(
        top: LumeSpacing.lg,
        bottom: LumeSpacing.xxl,
      ),
      itemExtent: LumeSizes.trackRow,
      itemCount: songs.length,
      itemBuilder: (context, index) => TrackRow(
        key: ValueKey(songs[index].id),
        track: songs[index],
        number: index + 1,
        onPlay: () => unawaited(
          ref.read(musicPlaybackProvider.notifier).play(songs, index: index),
        ),
      ),
    );
  }
}

/// Column headings over the Songs list. Title, Album and the length
/// column sort when clicked; the menu at the right has every order.
class SongsHeader extends ConsumerWidget {
  const SongsHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final order = ref.watch(songOrderControllerProvider);
    final sorter = ref.read(songOrderControllerProvider.notifier);
    final names = {
      SongSort.title: l10n.musicSortTitle,
      SongSort.artist: l10n.musicSortArtist,
      SongSort.album: l10n.musicSortAlbum,
      SongSort.dateAdded: l10n.musicSortDateAdded,
      SongSort.duration: l10n.musicSortDuration,
    };
    final arrow = order.ascending ? LucideIcons.arrowUp : LucideIcons.arrowDown;

    Widget heading(SongSort sort, {bool end = false}) {
      final active = order.by == sort;
      final color = active ? LumeColors.textPrimary : LumeColors.textTertiary;
      return Semantics(
        button: true,
        label: names[sort],
        excludeSemantics: true,
        child: FocusRing(
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          child: InkWell(
            onTap: () => sorter.sortBy(sort),
            borderRadius: BorderRadius.circular(LumeRadius.sm),
            child: Row(
              mainAxisAlignment: end
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              children: [
                if (sort == SongSort.duration)
                  Icon(LucideIcons.clock, size: 14, color: color)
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
                  color: LumeColors.textTertiary,
                ),
              ),
            ),
            const SizedBox(width: LumeSpacing.md),
            Expanded(flex: 5, child: heading(SongSort.title)),
            const SizedBox(width: LumeSpacing.md),
            Expanded(flex: 3, child: heading(SongSort.album)),
            SizedBox(
              width: LumeSizes.trackDuration,
              child: heading(SongSort.duration, end: true),
            ),
            SizedBox(
              width: LumeSizes.minHit,
              child: PopupMenuButton<SongSort>(
                tooltip: l10n.musicSortBy,
                padding: EdgeInsets.zero,
                color: LumeColors.panel,
                icon: const Icon(
                  LucideIcons.arrowUpDown,
                  size: 16,
                  color: LumeColors.textSecondary,
                ),
                onSelected: sorter.sortBy,
                itemBuilder: (context) => [
                  for (final MapEntry(key: sort, value: name) in names.entries)
                    PopupMenuItem(
                      value: sort,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: LumeType.body.copyWith(
                                color: sort == order.by
                                    ? LumeColors.accent
                                    : LumeColors.textPrimary,
                              ),
                            ),
                          ),
                          if (sort == order.by)
                            Icon(arrow, size: 14, color: LumeColors.accent),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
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
    return CardGrid(
      padding: const EdgeInsets.only(
        top: LumeSpacing.lg,
        bottom: LumeSpacing.xxl,
      ),
      count: albums.length,
      item: (context, index) => AlbumCard(album: albums[index]),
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
      padding: const EdgeInsets.only(
        top: LumeSpacing.lg,
        bottom: LumeSpacing.xxl,
      ),
      count: artists.length,
      item: (context, index) => ArtistCard(artist: artists[index]),
    );
  }
}
