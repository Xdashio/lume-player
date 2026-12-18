import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart' show pigmentOf;
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_mark.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/features/home/presentation/recent_videos.dart'
    show VideoFrame;
import 'package:lume/features/home/presentation/video_actions.dart';
import 'package:lume/features/home/presentation/video_labels.dart';
import 'package:lume/features/videos/application/library_videos.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// How many cards fit across a grid [width] wide (V-07).
int libraryColumns(double width) {
  const gap = LumeLibrary.gridGap;
  return ((width + gap) / (LumeLibrary.cardMinWidth + gap)).floor().clamp(
    1,
    12,
  );
}

/// A grid of library cards that fills [width], as slivers-free rows so it
/// can sit in a list below a header.
class LibraryGrid extends StatelessWidget {
  /// Creates the grid of [videos].
  const LibraryGrid({
    required this.videos,
    required this.width,
    this.caption,
    super.key,
  });

  /// The videos, in order.
  final List<LibraryVideo> videos;

  /// The width to fill.
  final double width;

  /// The line under each title; defaults to "year · length".
  final String Function(LibraryVideo video)? caption;

  @override
  Widget build(BuildContext context) {
    final columns = libraryColumns(width);
    const gap = LumeLibrary.gridGap;
    final card = (width - gap * (columns - 1)) / columns;
    return Wrap(
      spacing: gap,
      runSpacing: gap + LumeSpacing.xs,
      children: [
        for (final v in videos)
          SizedBox(
            width: card,
            child: LibraryCard(
              key: ValueKey('library-${v.item.id}'),
              video: v,
              caption: caption?.call(v),
            ),
          ),
      ],
    );
  }
}

/// "2016 · 1 h 56 min" under a library card: the year and the length,
/// whichever Lume knows.
String libraryCaption(AppLocalizations l10n, LibraryVideo v) => [
  if (v.year case final year?) '$year',
  ?videoLength(l10n, v.video.duration),
].join(' · ');

/// One video in a library grid (V-07): its frame, or a drawn poster
/// until it has played; the title with a check once watched; and a
/// caption. Click plays; right-click opens the video menu.
class LibraryCard extends ConsumerStatefulWidget {
  /// Creates the card for [video].
  const LibraryCard({required this.video, this.caption, this.art, super.key});

  /// The video.
  final LibraryVideo video;

  /// The line under the title; "year · length" when null.
  final String? caption;

  /// Shown until the video has a frame of its own; Lume's drawn poster
  /// when null. A next episode shows its show's art (V-09).
  final Widget? art;

  @override
  ConsumerState<LibraryCard> createState() => _LibraryCardState();
}

class _LibraryCardState extends ConsumerState<LibraryCard> {
  final _menu = MenuController();
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lume = context.lume;
    final v = widget.video;
    final video = v.video;
    final watched = v.state == WatchState.watched;
    final caption = widget.caption ?? libraryCaption(l10n, v);
    final chip = v.state == WatchState.inProgress
        ? timeLeft(l10n, video)
        : null;
    return Semantics(
      button: true,
      label: [
        v.title,
        if (watched) l10n.libraryWatched,
        ?chip,
        if (caption.isNotEmpty) caption,
      ].join(', '),
      excludeSemantics: true,
      child: LumeContextMenu(
        controller: _menu,
        entries: videoActions(
          context,
          ref,
          video,
          inHistory: video.lastPlayed != null,
        ),
        child: MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: FocusRing(
            borderRadius: BorderRadius.circular(LumeRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(LumeRadius.md),
              hoverColor: Colors.transparent,
              onTap: () => playRecentVideo(context, ref, video),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VideoFrame(
                    video: video,
                    chip: chip,
                    hover: _hover,
                    fallback: widget.art ?? VideoPoster(title: v.title),
                  ),
                  const SizedBox(height: LumeSpacing.sm),
                  Row(
                    children: [
                      if (watched) ...[
                        Icon(
                          LumeIcons.check,
                          key: const Key('library-watched'),
                          size: 14,
                          color: lume.textTertiary,
                        ),
                        const SizedBox(width: LumeSpacing.xs),
                      ],
                      Expanded(
                        child: Text(
                          v.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LumeType.bodyStrong.copyWith(
                            color: watched
                                ? lume.textSecondary
                                : lume.textPrimary,
                          ),
                        ),
                      ),
                    ],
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
        ),
      ),
    );
  }
}

/// A poster Lume draws for a video that has not played yet (V-07, like
/// D-15's drawn covers): the title set on its pigment with the Lume mark
/// in the corner. The same title always draws the same poster.
class VideoPoster extends StatelessWidget {
  /// Creates the poster for [title].
  const VideoPoster({required this.title, this.label = true, super.key});

  /// The video's clean title.
  final String title;

  /// Whether the title is written on the poster. Episode rows leave it
  /// off, since the show's name would repeat on every row.
  final bool label;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: pigmentOf(title),
    child: !label
        ? Center(
            child: LumeMark.glyph(
              size: LumeLibrary.posterMark,
              color: LumeDrawnArt.ink.withValues(alpha: 0.6),
            ),
          )
        : LayoutBuilder(
            builder: (context, box) {
              final size = (box.maxWidth * LumeLibrary.posterTitle).clamp(
                12.0,
                28.0,
              );
              return Padding(
                padding: const EdgeInsets.all(LumeSpacing.md),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: LumeType.titleL.copyWith(
                          fontSize: size,
                          height: 1.1,
                          color: LumeDrawnArt.ink,
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.topRight,
                      child: LumeMark.glyph(
                        size: LumeLibrary.posterMark,
                        color: LumeDrawnArt.ink.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
  );
}

/// The filter buttons and the sort menu over a library grid.
class LibraryControls extends StatelessWidget {
  /// Creates the controls.
  const LibraryControls({
    required this.filter,
    required this.onFilter,
    required this.sort,
    required this.onSort,
    this.sorts = LibrarySort.values,
    super.key,
  });

  /// The orders offered; shows have no year.
  final List<LibrarySort> sorts;

  /// The chosen filter.
  final LibraryFilter filter;

  /// Picks a filter.
  final ValueChanged<LibraryFilter> onFilter;

  /// The chosen order.
  final LibrarySort sort;

  /// Picks an order.
  final ValueChanged<LibrarySort> onSort;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lume = context.lume;
    String sortLabel(LibrarySort s) => switch (s) {
      LibrarySort.recentlyWatched => l10n.librarySortRecentlyWatched,
      LibrarySort.title => l10n.librarySortTitle,
      LibrarySort.year => l10n.librarySortYear,
      LibrarySort.recentlyAdded => l10n.librarySortRecentlyAdded,
    };
    return Wrap(
      spacing: LumeSpacing.lg,
      runSpacing: LumeSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        SegmentedButton<LibraryFilter>(
          key: const Key('library-filter'),
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: LibraryFilter.all,
              label: Text(l10n.historyAll),
            ),
            ButtonSegment(
              value: LibraryFilter.notWatched,
              label: Text(l10n.libraryNotWatched),
            ),
            ButtonSegment(
              value: LibraryFilter.inProgress,
              label: Text(l10n.historyInProgress),
            ),
            ButtonSegment(
              value: LibraryFilter.watched,
              label: Text(l10n.historyWatched),
            ),
          ],
          selected: {filter},
          onSelectionChanged: (s) => onFilter(s.single),
        ),
        LumeMenuButton(
          buttonKey: const Key('library-sort'),
          tooltip: l10n.librarySort,
          entries: [
            for (final s in sorts)
              LumeMenuItem(
                id: 'library-sort-${s.name}',
                label: sortLabel(s),
                onSelected: () => onSort(s),
              ),
          ],
          label: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: LumeSpacing.sm,
              vertical: LumeSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LumeIcons.arrowUpDown,
                  size: 16,
                  color: lume.textSecondary,
                ),
                const SizedBox(width: LumeSpacing.xs),
                Text(
                  sortLabel(sort),
                  style: LumeType.bodyStrong.copyWith(color: lume.textPrimary),
                ),
                const SizedBox(width: LumeSpacing.xs),
                Icon(
                  LumeIcons.chevronDown,
                  size: 14,
                  color: lume.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The folder a set of videos lives in, short, for a page's summary.
String? libraryFolder(Iterable<LibraryVideo> videos) {
  final folder = commonFolder(videos.map((v) => v.item.path));
  return folder == null ? null : shortFolder(folder);
}

/// The folder a single video sits in, by name, like "Clips".
String parentName(LibraryVideo v) => p.basename(p.dirname(v.item.path));
