import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/filename_parser.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/application/recent_groups.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Recent on Home (docs/07 — Home, D-11): the unfinished videos first,
/// the newest large with the rest beside it, then everything else in a
/// grid that adds columns as the window widens, with a show's episodes
/// stacked into one card.
class RecentVideos extends ConsumerWidget {
  /// Creates the Recent page for [videos], newest first.
  const RecentVideos({required this.videos, super.key});

  /// The videos to show.
  final List<RecentVideo> videos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final groups = groupRecent(videos);
    final cont = groups.continueWatching;
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: l10n.homeRecent,
            actions: [
              TextButton.icon(
                onPressed: () => pickAndOpenFiles(context, ref),
                icon: const Icon(LumeIcons.folderOpen, size: 18),
                label: Text(
                  '${l10n.homeOpenFile} '
                  '${l10n.homeOpenShortcut(openFileShortcutLabel(l10n))}',
                ),
                style: TextButton.styleFrom(
                  foregroundColor: context.lume.textPrimary,
                  textStyle: LumeType.bodyStrong,
                ),
              ),
            ],
          ),
          const SizedBox(height: LumeLayout.headerGap),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) => ListView(
                key: const PageStorageKey('recent'),
                padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
                children: [
                  if (cont.isNotEmpty) ...[
                    _Heading(l10n.recentContinue),
                    _ContinueWatching(
                      videos: cont,
                      width: constraints.maxWidth,
                    ),
                    if (groups.rest.isNotEmpty) ...[
                      const SizedBox(height: LumeSpacing.xxxl),
                      _Heading(l10n.recentEarlier),
                    ],
                  ],
                  _Grid(entries: groups.rest, width: constraints.maxWidth),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: LumeSpacing.md),
    child: Text(
      text,
      style: LumeType.title.copyWith(color: context.lume.textPrimary),
    ),
  );
}

/// The newest unfinished video large, the next ones beside it (or under
/// it on a narrow window) as rows with a small thumbnail.
class _ContinueWatching extends StatelessWidget {
  const _ContinueWatching({required this.videos, required this.width});

  final List<RecentVideo> videos;
  final double width;

  @override
  Widget build(BuildContext context) {
    final lead = RecentVideoCard(
      key: const Key('recent-lead'),
      video: videos.first,
      layout: RecentCardLayout.lead,
    );
    final rows = [
      for (final v in videos.skip(1))
        Padding(
          padding: const EdgeInsets.only(bottom: LumeSpacing.md),
          child: RecentVideoCard(video: v, layout: RecentCardLayout.row),
        ),
    ];
    final leadWidth = math.min(
      LumeRecent.leadMaxWidth,
      width < LumeRecent.stripBeside ? width : (width - LumeSpacing.xl) * 0.6,
    );
    final sizedLead = SizedBox(width: leadWidth, child: lead);
    if (rows.isEmpty) {
      return Align(alignment: Alignment.centerLeft, child: sizedLead);
    }
    if (width < LumeRecent.stripBeside) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: Alignment.centerLeft, child: sizedLead),
          const SizedBox(height: LumeSpacing.lg),
          ...rows,
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sizedLead,
        const SizedBox(width: LumeSpacing.xl),
        Expanded(child: Column(children: rows)),
      ],
    );
  }
}

/// Everything else on Recent: cards in columns of at most
/// [LumeSizes.recentCardMaxWidth] that fill [width].
class _Grid extends StatelessWidget {
  const _Grid({required this.entries, required this.width});

  final List<RecentEntry> entries;
  final double width;

  @override
  Widget build(BuildContext context) {
    const gap = LumeSpacing.lg;
    final columns = ((width + gap) / (LumeSizes.recentCardMaxWidth + gap))
        .ceil()
        .clamp(1, 12);
    final cardWidth = (width - gap * (columns - 1)) / columns;
    return Wrap(
      spacing: gap,
      runSpacing: LumeSpacing.xl,
      children: [
        for (final entry in entries)
          SizedBox(
            width: cardWidth,
            child: switch (entry) {
              RecentSingle(:final video) => RecentVideoCard(
                key: ValueKey(video.mediaKey),
                video: video,
              ),
              final RecentSeries series => RecentSeriesCard(
                key: ValueKey('series-${series.name}'),
                series: series,
              ),
            },
          ),
      ],
    );
  }
}

/// How much of [video] is left, like "42 min left" (D-11: state, not a
/// label). Null when Lume doesn't know its length.
String? timeLeft(AppLocalizations l10n, RecentVideo video) {
  if (video.duration <= Duration.zero) return null;
  final left = video.duration - video.position;
  if (left <= Duration.zero) return null;
  final minutes = (left.inSeconds / 60).ceil();
  if (minutes < 60) return l10n.recentMinutesLeft(minutes);
  return l10n.recentHoursLeft(minutes ~/ 60, minutes % 60);
}

/// What the file name says beside the title (V-01): "S1 E4" for an
/// episode, the year for a film, or null when it says neither.
String? videoDetail(AppLocalizations l10n, ParsedName name) {
  final episode = name.episode;
  if (episode != null) {
    final season = name.season;
    return season == null
        ? l10n.videoEpisodeOnly(episode)
        : l10n.videoEpisode(season, episode);
  }
  return name.year?.toString();
}

/// What a Recent card says under its title: the year or episode, then
/// how much is left of an unfinished video, or that the file is gone.
/// A new or watched video says only its year or episode; its bar shows
/// the rest.
String recentCaption(AppLocalizations l10n, RecentVideo video) {
  final state = _recentState(l10n, video);
  final detail = videoDetail(l10n, video.name);
  return [?detail, if (state.isNotEmpty) state].join(' · ');
}

String _recentState(AppLocalizations l10n, RecentVideo video) {
  if (video.missing) return l10n.recentMissing;
  if (video.completed) return '';
  final at = video.resumeAt;
  if (at == null) return '';
  return timeLeft(l10n, video) ?? l10n.recentResume(formatPlaybackTime(at));
}

/// Where a Recent card sits.
enum RecentCardLayout {
  /// In the grid: thumbnail over title.
  grid,

  /// The large unfinished video at the top.
  lead,

  /// Beside the large one: small thumbnail, title to its right.
  row,
}

/// One video on Recent. Click plays; right-click: Remove from recent,
/// Show in folder.
class RecentVideoCard extends ConsumerStatefulWidget {
  /// Creates the card for [video].
  const RecentVideoCard({
    required this.video,
    this.layout = RecentCardLayout.grid,
    super.key,
  });

  /// The video shown.
  final RecentVideo video;

  /// Where the card sits.
  final RecentCardLayout layout;

  @override
  ConsumerState<RecentVideoCard> createState() => _RecentVideoCardState();
}

class _RecentVideoCardState extends ConsumerState<RecentVideoCard> {
  final _menu = MenuController();

  RecentVideo get video => widget.video;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final caption = recentCaption(l10n, video);
    final thumb = _Frame(video: video);
    final title = Text(
      video.displayTitle,
      maxLines: widget.layout == RecentCardLayout.row ? 2 : 1,
      overflow: TextOverflow.ellipsis,
      style:
          (widget.layout == RecentCardLayout.lead
                  ? LumeType.title
                  : LumeType.bodyStrong)
              .copyWith(color: context.lume.textPrimary),
    );
    final captionText = Text(
      caption,
      maxLines: 1,
      style:
          (widget.layout == RecentCardLayout.lead
                  ? LumeType.body
                  : LumeType.caption)
              .copyWith(color: context.lume.textSecondary),
    );
    final body = switch (widget.layout) {
      RecentCardLayout.row => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: LumeRecent.stripThumb, child: thumb),
          const SizedBox(width: LumeSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [title, captionText],
            ),
          ),
        ],
      ),
      RecentCardLayout.lead => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          thumb,
          const SizedBox(height: LumeSpacing.md),
          title,
          captionText,
        ],
      ),
      RecentCardLayout.grid => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: LumeRecent.stack),
          thumb,
          const SizedBox(height: LumeSpacing.sm),
          title,
          captionText,
        ],
      ),
    };
    return Semantics(
      button: true,
      label: caption.isEmpty
          ? video.displayTitle
          : '${video.displayTitle}, $caption',
      excludeSemantics: true,
      child: LumeContextMenu(
        controller: _menu,
        entries: [
          LumeMenuItem(
            label: l10n.recentRemove,
            onSelected: () => unawaited(
              ref
                  .read(recentControllerProvider.notifier)
                  .remove(video.mediaKey),
            ),
          ),
          LumeMenuItem(
            label: l10n.recentShowInFolder,
            onSelected: () => unawaited(_showInFolder()),
          ),
        ],
        child: FocusRing(
          borderRadius: BorderRadius.circular(LumeRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(LumeRadius.md),
            hoverColor: context.lume.controlHover,
            onTap: video.missing
                ? () => _explainMissing(context, ref)
                : () => openDroppedFiles(context, ref, [video.path]),
            child: body,
          ),
        ),
      ),
    );
  }

  /// A missing file can't play: say so, and offer to take it off Recent.
  void _explainMissing(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(recentControllerProvider.notifier);
    unawaited(
      showToast(
        context,
        l10n.recentMissingToast(video.displayTitle),
        actions: [
          (
            label: l10n.recentRemoveShort,
            onPressed: () => unawaited(controller.remove(video.mediaKey)),
          ),
        ],
      ),
    );
  }

  Future<void> _showInFolder() async {
    final l10n = AppLocalizations.of(context);
    final shown = await ref
        .read(recentControllerProvider.notifier)
        .showInFolder(video.path);
    if (!shown && mounted) {
      unawaited(showToast(context, l10n.recentRevealFailed));
    }
  }
}

/// A 16:9 thumbnail with its progress bar, dimmed when the file is gone.
class _Frame extends StatelessWidget {
  const _Frame({required this.video});

  final RecentVideo video;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LumeRadius.md),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: video.missing ? 0.35 : 1,
              child: _Thumbnail(video: video),
            ),
            if (video.missing)
              Center(
                child: Icon(
                  LumeIcons.fileWarning,
                  size: LumeSizes.dropZoneIcon,
                  color: context.lume.textSecondary,
                ),
              )
            else
              Align(
                alignment: Alignment.bottomCenter,
                child: _Progress(
                  value: video.progress,
                  watched: video.completed,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A show's played episodes as one card, its edges stacked over the
/// frame of the episode it plays: "8 episodes, 2 watched".
class RecentSeriesCard extends ConsumerStatefulWidget {
  /// Creates the card for [series].
  const RecentSeriesCard({required this.series, super.key});

  /// The show and its episodes.
  final RecentSeries series;

  @override
  ConsumerState<RecentSeriesCard> createState() => _RecentSeriesCardState();
}

class _RecentSeriesCardState extends ConsumerState<RecentSeriesCard> {
  final _menu = MenuController();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final series = widget.series;
    final next = series.next;
    final caption = l10n.recentSeries(series.episodes.length, series.watched);
    Widget edge(double inset, Color color) => Padding(
      padding: EdgeInsets.symmetric(horizontal: inset),
      child: Container(
        height: LumeRecent.stackEdge,
        decoration: BoxDecoration(
          color: color,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(LumeRadius.sm),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      label: '${series.name}, $caption',
      excludeSemantics: true,
      child: LumeContextMenu(
        controller: _menu,
        entries: [
          LumeMenuItem(
            label: l10n.recentRemove,
            onSelected: () {
              final controller = ref.read(recentControllerProvider.notifier);
              for (final e in series.episodes) {
                unawaited(controller.remove(e.mediaKey));
              }
            },
          ),
        ],
        child: FocusRing(
          borderRadius: BorderRadius.circular(LumeRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(LumeRadius.md),
            hoverColor: context.lume.controlHover,
            onTap: () => openDroppedFiles(context, ref, [next.path]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                edge(LumeSpacing.lg, context.lume.panelBorder),
                const SizedBox(
                  height: LumeRecent.stack / 2 - LumeRecent.stackEdge,
                ),
                edge(LumeSpacing.sm, context.lume.textTertiary),
                const SizedBox(
                  height: LumeRecent.stack / 2 - LumeRecent.stackEdge,
                ),
                _Frame(video: next),
                const SizedBox(height: LumeSpacing.sm),
                Text(
                  series.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LumeType.bodyStrong.copyWith(
                    color: context.lume.textPrimary,
                  ),
                ),
                Text(
                  caption,
                  maxLines: 1,
                  style: LumeType.caption.copyWith(
                    color: context.lume.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.video});

  final RecentVideo video;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: context.lume.tile,
      child: Center(
        child: Icon(
          LumeIcons.film,
          size: LumeSizes.dropZoneIcon,
          color: context.lume.textTertiary,
        ),
      ),
    );
    final file = video.thumbnail;
    if (file == null) return placeholder;
    return Image.file(
      file,
      fit: BoxFit.cover,
      cacheWidth: LumeSizes.recentThumbnailDecode,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.value, required this.watched});

  final double value;

  /// Watched to the end: a quiet full bar, not amber.
  final bool watched;

  @override
  Widget build(BuildContext context) {
    if (value <= 0) return const SizedBox.shrink();
    return SizedBox(
      height: LumeSizes.recentProgress,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: context.lume.progressTrack),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value,
            child: ColoredBox(
              color: watched ? context.lume.textTertiary : context.lume.accent,
            ),
          ),
        ],
      ),
    );
  }
}
