import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/empty_state.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart'
    show SettingsPage;
import 'package:lume/features/videos/application/library_videos.dart';
import 'package:lume/features/videos/application/shows.dart';
import 'package:lume/features/videos/presentation/library_grid.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/video_library.dart';
import 'package:material_ui/material_ui.dart';

/// Every show in the video library, as it changes (V-08).
final libraryShowsProvider = Provider.autoDispose<List<LibraryShow>?>((ref) {
  final videos = ref.watch(libraryVideosProvider).value;
  return videos == null ? null : groupShows(videos);
});

/// "2 seasons · 3 of 6 watched" under a show (V-08).
String showCaption(AppLocalizations l10n, LibraryShow show) {
  final total = show.episodes.length;
  final watched = show.watchedCount;
  return [
    if (show.seasons.length > 1)
      l10n.librarySeasonCount(show.seasons.length)
    else if (watched == 0)
      l10n.libraryEpisodeCount(total),
    if (watched == total)
      l10n.libraryAllWatched
    else if (watched > 0)
      l10n.libraryWatchedOf(watched, total),
  ].join(' · ');
}

/// "S1 E4" for an episode.
String episodeLabel(AppLocalizations l10n, LibraryVideo e) =>
    l10n.videoEpisode(e.item.season ?? 1, e.item.episode ?? 0);

/// Shows (V-08): a grid of the shows in the video folders, with the same
/// filters and sort as Movies. A card opens the show's page.
class ShowsPage extends ConsumerStatefulWidget {
  const ShowsPage({super.key});

  @override
  ConsumerState<ShowsPage> createState() => _ShowsPageState();
}

class _ShowsPageState extends ConsumerState<ShowsPage> {
  static const _storageId = 'shelf-shows';
  static const _sorts = [
    LibrarySort.recentlyWatched,
    LibrarySort.title,
    LibrarySort.recentlyAdded,
  ];

  LibraryFilter _filter = LibraryFilter.all;
  LibrarySort _sort = LibrarySort.recentlyWatched;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final saved = PageStorage.maybeOf(context)
        ?.readState(context, identifier: _storageId);
    if (saved case (final LibraryFilter f, final LibrarySort s)) {
      _filter = f;
      _sort = s;
    }
  }

  void _save() =>
      PageStorage.maybeOf(context)
          ?.writeState(context, (_filter, _sort), identifier: _storageId);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final folders = ref.watch(videoFolderListProvider).value;
    final scanning = ref.watch(videoScanningProvider).value ?? false;
    final all = ref.watch(libraryShowsProvider) ?? const <LibraryShow>[];
    final shown = sortShows(filterShows(all, _filter), _sort);

    final Widget body;
    if (folders != null && folders.isEmpty) {
      body = EmptyState(
        key: const Key('library-no-folders'),
        title: l10n.libraryNoFolders,
        body: l10n.libraryNoFoldersBody,
        actions: [
          FilledButton(
            key: const Key('library-add-folder'),
            onPressed: () => context.go(SettingsPage.library.path),
            child: Text(l10n.libraryAddFolder),
          ),
        ],
      );
    } else if (all.isEmpty) {
      body = EmptyState(
        key: const Key('library-empty'),
        title: scanning ? l10n.settingsVideoScanning : l10n.libraryNoShows,
        body: scanning ? null : l10n.libraryNoShowsBody,
      );
    } else {
      body = LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final columns = libraryColumns(width);
          const gap = LumeLibrary.gridGap;
          final card = (width - gap * (columns - 1)) / columns;
          return ListView(
            key: const PageStorageKey(_storageId),
            padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
            children: [
              LibraryControls(
                filter: _filter,
                onFilter: (f) => setState(() {
                  _filter = f;
                  _save();
                }),
                sort: _sort,
                sorts: _sorts,
                onSort: (s) => setState(() {
                  _sort = s;
                  _save();
                }),
              ),
              const SizedBox(height: LumeSpacing.lg),
              if (shown.isEmpty)
                Text(
                  l10n.libraryNoMatch,
                  style: LumeType.body.copyWith(
                    color: context.lume.textSecondary,
                  ),
                )
              else
                Wrap(
                  spacing: gap,
                  runSpacing: gap + LumeSpacing.xs,
                  children: [
                    for (final show in shown)
                      SizedBox(
                        width: card,
                        child: ShowCard(
                          key: ValueKey('show-${show.title}'),
                          show: show,
                        ),
                      ),
                  ],
                ),
            ],
          );
        },
      );
    }

    final started = all.where((s) => s.state == WatchState.inProgress).length;
    final episodes = [for (final s in all) ...s.episodes];
    final folder = libraryFolder(episodes);
    final count = l10n.libraryShowCount(all.length);
    final summary = [
      if (folder == null) count else l10n.libraryInFolder(count, folder),
      if (started > 0) l10n.libraryInProgressCount(started),
    ].join(' · ');

    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: l10n.navShows),
          if (all.isNotEmpty)
            Text(
              summary,
              key: const Key('library-summary'),
              style: LumeType.body.copyWith(color: context.lume.textSecondary),
            ),
          const SizedBox(height: LumeLayout.headerGap),
          Expanded(child: body),
        ],
      ),
    );
  }
}

/// A show's picture: the frame of its latest played episode, or a drawn
/// poster until one has played.
class ShowArt extends StatelessWidget {
  const ShowArt({required this.show, super.key});

  final LibraryShow show;

  @override
  Widget build(BuildContext context) {
    final poster = VideoPoster(title: show.title);
    final file = show.cover?.video.thumbnail;
    if (file == null) return poster;
    return Image.file(
      file,
      fit: BoxFit.cover,
      cacheWidth: LumeSizes.recentThumbnailDecode,
      errorBuilder: (context, error, stackTrace) => poster,
    );
  }
}

/// One show in the Shows grid: its picture with how far through it is,
/// the next episode on the corner, and "2 seasons · 3 of 6 watched".
class ShowCard extends StatelessWidget {
  const ShowCard({required this.show, super.key});

  final LibraryShow show;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lume = context.lume;
    final next = show.nextUp;
    final chip = next == null
        ? null
        : l10n.showNextChip(episodeLabel(l10n, next));
    final caption = showCaption(l10n, show);
    final watched = show.state == WatchState.watched;
    final share = show.episodes.isEmpty
        ? 0.0
        : show.watchedCount / show.episodes.length;
    return Semantics(
      button: true,
      label: [show.title, ?chip, caption].join(', '),
      excludeSemantics: true,
      child: FocusRing(
        borderRadius: BorderRadius.circular(LumeRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(LumeRadius.md),
          hoverColor: Colors.transparent,
          onTap: () => context.go(showPath(show.title)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(LumeRadius.md),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ShowArt(show: show),
                      if (chip != null)
                        Positioned(
                          right: LumeSpacing.sm,
                          bottom: LumeSpacing.sm + LumeSizes.recentProgress,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: LumeRecent.chipScrim,
                              borderRadius: BorderRadius.circular(
                                LumeRadius.sm,
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: LumeSpacing.xs + 2,
                                vertical: 1,
                              ),
                              child: Text(
                                chip,
                                style: LumeType.caption.copyWith(
                                  color: LumeRecent.chipText,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (share > 0)
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: SizedBox(
                            height: LumeSizes.recentProgress,
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                ColoredBox(color: lume.progressTrack),
                                FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: share,
                                  child: ColoredBox(
                                    color: watched
                                        ? lume.textTertiary
                                        : lume.accent,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: LumeSpacing.sm),
              Text(
                show.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LumeType.bodyStrong.copyWith(
                  color: watched ? lume.textSecondary : lume.textPrimary,
                ),
              ),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: LumeType.caption.copyWith(color: lume.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
