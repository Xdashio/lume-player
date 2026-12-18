import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/empty_state.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/features/home/presentation/recent_videos.dart'
    show VideoFrame;
import 'package:lume/features/home/presentation/video_actions.dart';
import 'package:lume/features/home/presentation/video_labels.dart';
import 'package:lume/features/videos/application/library_videos.dart';
import 'package:lume/features/videos/application/shows.dart';
import 'package:lume/features/videos/presentation/library_grid.dart';
import 'package:lume/features/videos/presentation/shows_page.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// One show (V-08): its picture, how far through it is and a button for
/// the next episode, then each season's episodes in order.
class ShowPage extends ConsumerWidget {
  /// Creates the page of the show named [title].
  const ShowPage({required this.title, super.key});

  /// The show's name, as in its address.
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final shows = ref.watch(libraryShowsProvider);
    final show = shows == null ? null : findShow(shows, title);
    if (show == null) {
      return PageFrame(
        subPage: true,
        child: shows == null
            ? const SizedBox.shrink()
            : EmptyState(
                key: const Key('show-gone'),
                title: l10n.showGone,
                actions: [
                  TextButton(
                    onPressed: () => context.go('/videos/shows'),
                    child: Text(l10n.navShows),
                  ),
                ],
              ),
      );
    }
    final next = show.nextUp;
    return PageFrame(
      subPage: true,
      child: ListView(
        key: PageStorageKey('show-$title'),
        padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
        children: [
          _Header(show: show),
          for (final season in show.seasons) ...[
            const SizedBox(height: LumeSpacing.xxl),
            Text(
              l10n.showSeason(season),
              style: LumeType.title.copyWith(color: context.lume.textPrimary),
            ),
            const SizedBox(height: LumeSpacing.sm),
            for (final e in show.season(season))
              EpisodeRow(
                key: ValueKey('episode-${e.item.id}'),
                episode: e,
                showTitle: show.title,
                upNext: identical(e, next),
              ),
          ],
        ],
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.show});

  final LibraryShow show;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lume = context.lume;
    final target = show.playTarget;
    final label = episodeLabel(l10n, target);
    final resume = target.state == WatchState.inProgress;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        SizedBox(
          width: LumeLibrary.showArtWidth,
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(LumeRadius.md),
              child: ShowArt(show: show),
            ),
          ),
        ),
        const SizedBox(width: LumeSpacing.xxl),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.showLabel,
                style: LumeType.caption.copyWith(color: lume.textTertiary),
              ),
              const SizedBox(height: LumeSpacing.xs),
              Semantics(
                header: true,
                child: Text(
                  show.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: LumeType.titleL.copyWith(color: lume.textPrimary),
                ),
              ),
              const SizedBox(height: LumeSpacing.xs),
              Text(
                [
                  l10n.librarySeasonCount(show.seasons.length),
                  l10n.libraryEpisodeCount(show.episodes.length),
                  if (show.watchedCount > 0)
                    l10n.libraryWatchedOf(
                      show.watchedCount,
                      show.episodes.length,
                    ),
                ].join(' · '),
                style: LumeType.body.copyWith(color: lume.textSecondary),
              ),
              const SizedBox(height: LumeSpacing.lg),
              FilledButton.icon(
                key: const Key('show-play'),
                onPressed: () => playRecentVideo(context, ref, target.video),
                icon: const Icon(LumeIcons.play, size: 14),
                label: Text(
                  resume ? l10n.showResume(label) : l10n.showPlay(label),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One episode on a show's page: its number, frame, length and how far
/// through it is. Click plays; right-click and ⋯ open the video menu.
class EpisodeRow extends ConsumerStatefulWidget {
  const EpisodeRow({
    required this.episode,
    required this.showTitle,
    this.upNext = false,
    super.key,
  });

  /// The episode.
  final LibraryVideo episode;

  /// Its show, for the drawn poster.
  final String showTitle;

  /// Whether it is the one to watch next.
  final bool upNext;

  @override
  ConsumerState<EpisodeRow> createState() => _EpisodeRowState();
}

class _EpisodeRowState extends ConsumerState<EpisodeRow> {
  final _menu = MenuController();
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lume = context.lume;
    final e = widget.episode;
    final video = e.video;
    final number = e.item.episode ?? 0;
    final when = video.lastPlayed;
    final status = switch (e.state) {
      WatchState.watched => l10n.historyWatched,
      WatchState.inProgress => timeLeft(l10n, video) ?? '',
      WatchState.notWatched => widget.upNext ? l10n.showUpNext : '',
    };
    final caption = [
      ?videoLength(l10n, video.duration),
      if (when != null) lastWatchedLabel(context, when),
    ].join(' · ');
    final entries = videoActions(context, ref, video, inHistory: when != null);
    return Semantics(
      button: true,
      label: [
        l10n.showEpisode(number),
        if (status.isNotEmpty) status,
        if (caption.isNotEmpty) caption,
      ].join(', '),
      child: LumeContextMenu(
        controller: _menu,
        entries: entries,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: FocusRing(
            borderRadius: BorderRadius.circular(LumeRadius.md),
            child: InkWell(
              onFocusChange: (f) => setState(() => _focus = f),
              borderRadius: BorderRadius.circular(LumeRadius.md),
              hoverColor: lume.controlHover,
              onTap: () => playRecentVideo(context, ref, video),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: LumeHistory.rowPadding,
                  vertical: LumeSpacing.xs + 2,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: LumeLibrary.episodeNumberWidth,
                      child: Text(
                        '$number',
                        style: LumeType.bodyStrong.copyWith(
                          color: lume.textTertiary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: LumeLibrary.episodeThumbWidth,
                      child: VideoFrame(
                        video: video,
                        fallback: VideoPoster(
                          title: widget.showTitle,
                          label: false,
                        ),
                      ),
                    ),
                    const SizedBox(width: LumeSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.showEpisode(number),
                            style: LumeType.bodyStrong.copyWith(
                              color: e.state == WatchState.watched
                                  ? lume.textSecondary
                                  : lume.textPrimary,
                            ),
                          ),
                          if (caption.isNotEmpty)
                            Text(
                              caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LumeType.caption.copyWith(
                                color: lume.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    SizedBox(
                      width: LumeHistory.progressWidth,
                      child: Row(
                        children: [
                          if (e.state == WatchState.watched) ...[
                            Icon(
                              LumeIcons.check,
                              size: 14,
                              color: lume.textTertiary,
                            ),
                            const SizedBox(width: LumeSpacing.xs),
                          ],
                          Flexible(
                            child: Text(
                              status,
                              key: Key('episode-status-${e.item.id}'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LumeType.body.copyWith(
                                color: widget.upNext
                                    ? lume.textPrimary
                                    : lume.textSecondary,
                                fontWeight: widget.upNext
                                    ? FontWeight.w600
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Opacity(
                      opacity: _hover || _focus ? 1 : 0,
                      child: LumeMenuButton(
                        key: Key('episode-more-${e.item.id}'),
                        entries: entries,
                        tooltip: l10n.historyMore(l10n.showEpisode(number)),
                        icon: const Icon(LumeIcons.ellipsis, size: 18),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
