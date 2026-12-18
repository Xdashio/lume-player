import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/application/recent_groups.dart';
import 'package:lume/features/home/presentation/history_list.dart';
import 'package:lume/features/home/presentation/video_actions.dart';
import 'package:lume/features/home/presentation/video_labels.dart';
import 'package:lume/features/home/presentation/video_thumbnail.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

export 'video_labels.dart';

/// How many Continue watching cards fit a row [width] wide (V-03).
int continueFit(double width) {
  const gap = LumeRecent.continueGap;
  return ((width + gap) / (LumeRecent.continueMinCard + gap)).floor().clamp(
    1,
    continueWatchingMax,
  );
}

/// Recent on Home (docs/07 — Home, D-11, V-03, V-04): the unfinished
/// videos first in one row of even cards, then History, every video
/// played in day groups with a filter and a search.
class RecentVideos extends ConsumerStatefulWidget {
  /// Creates the Recent page for [videos], newest first.
  const RecentVideos({
    required this.videos,
    this.now,
    this.historyOnly = false,
    super.key,
  });

  /// The videos to show.
  final List<RecentVideo> videos;

  /// The time the day groups are counted from; now when null (tests).
  final DateTime? now;

  /// The History page (V-09): the list alone, without Continue watching,
  /// which Watch home shows.
  final bool historyOnly;

  @override
  ConsumerState<RecentVideos> createState() => _RecentVideosState();
}

/// One line of the page's list.
sealed class _Line {
  const _Line();
}

final class _DayLine extends _Line {
  const _DayLine(this.day);

  final HistoryDay day;
}

final class _VideoLine extends _Line {
  const _VideoLine(this.video);

  final RecentVideo video;
}

class _RecentVideosState extends ConsumerState<RecentVideos> {
  final _search = TextEditingController();
  final _historyKey = GlobalKey();
  var _filter = HistoryFilter.all;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _seeAll() {
    setState(() => _filter = HistoryFilter.inProgress);
    final target = _historyKey.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: LumeMotion.slow,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final groups = groupRecent(widget.videos);
    final cont = widget.historyOnly
        ? const <RecentVideo>[]
        : groups.continueWatching;
    final shown = filterHistory(
      groups.history,
      filter: _filter,
      query: _search.text,
    );
    final lines = <_Line>[
      for (final (day, videos) in groupByDay(
        shown,
        widget.now ?? DateTime.now(),
      )) ...[_DayLine(day), for (final v in videos) _VideoLine(v)],
    ];
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: widget.historyOnly ? l10n.historyTitle : l10n.homeRecent,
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
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final fit = continueFit(width);
                final top = <Widget>[
                  if (cont.isNotEmpty) ...[
                    Row(
                      children: [
                        Expanded(child: _Heading(l10n.recentContinue)),
                        if (cont.length > fit)
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: LumeSpacing.md,
                            ),
                            child: TextButton(
                              key: const Key('continue-see-all'),
                              onPressed: _seeAll,
                              style: TextButton.styleFrom(
                                foregroundColor: context.lume.textSecondary,
                                textStyle: LumeType.bodyStrong,
                              ),
                              child: Text(l10n.historySeeAll(cont.length)),
                            ),
                          ),
                      ],
                    ),
                    _ContinueWatching(videos: cont, width: width),
                    const SizedBox(height: LumeSpacing.xxl),
                  ],
                  HistoryHeader(
                    key: _historyKey,
                    filter: _filter,
                    onFilter: (f) => setState(() => _filter = f),
                    search: _search,
                    showTitle: !widget.historyOnly,
                  ),
                  const SizedBox(height: LumeSpacing.md),
                  HistoryColumnLabels(width: width),
                  if (lines.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(LumeHistory.rowPadding),
                      child: Text(
                        _search.text.trim().isEmpty
                            ? l10n.historyEmpty
                            : l10n.historyNoMatch(_search.text.trim()),
                        style: LumeType.body.copyWith(
                          color: context.lume.textSecondary,
                        ),
                      ),
                    ),
                ];
                return ListView.builder(
                  key: PageStorageKey(
                    widget.historyOnly ? 'history' : 'recent',
                  ),
                  padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
                  itemCount: top.length + lines.length,
                  itemBuilder: (context, i) {
                    if (i < top.length) return top[i];
                    return switch (lines[i - top.length]) {
                      _DayLine(:final day) => HistoryDayHeading(day),
                      _VideoLine(:final video) => HistoryRow(
                        key: ValueKey('history-${video.mediaKey}'),
                        video: video,
                        width: width,
                      ),
                    };
                  },
                );
              },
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

/// Unfinished videos in one row of even cards (V-03): as many as fit
/// at [LumeRecent.continueMinCard] or wider, newest first.
class _ContinueWatching extends StatelessWidget {
  const _ContinueWatching({required this.videos, required this.width});

  final List<RecentVideo> videos;
  final double width;

  @override
  Widget build(BuildContext context) => EvenCardRow(
    width: width,
    children: [
      for (final v in videos.take(continueFit(width)))
        RecentVideoCard(key: ValueKey(v.mediaKey), video: v),
    ],
  );
}

/// Cards in one row, all the same width (V-03, V-09): as many as
/// [continueFit] allows for [width]; the rest are left out.
class EvenCardRow extends StatelessWidget {
  /// Creates the row.
  const EvenCardRow({required this.width, required this.children, super.key});

  /// The row's width.
  final double width;

  /// The cards, in order.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    const gap = LumeRecent.continueGap;
    final fit = continueFit(width);
    final cardWidth = (width - gap * (fit - 1)) / fit;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, card) in children.take(fit).indexed) ...[
          if (i > 0) const SizedBox(width: gap),
          SizedBox(width: cardWidth, child: card),
        ],
      ],
    );
  }
}

/// What a Recent card says under its title (V-03): the year or episode,
/// then when it was last watched, or that the file is gone. How much is
/// left sits on the thumbnail.
String recentCaption(
  AppLocalizations l10n,
  RecentVideo video, {
  String? lastWatched,
}) {
  final detail = videoDetail(l10n, video.name);
  final when = video.missing ? l10n.recentMissing : lastWatched;
  return [?detail, ?when].join(' · ');
}

/// What the chip on a thumbnail says: how much is left of an unfinished
/// video, or where it stopped when its length is unknown.
String? recentChip(AppLocalizations l10n, RecentVideo video) {
  if (video.missing || video.completed) return null;
  final at = video.resumeAt;
  if (at == null) return null;
  return timeLeft(l10n, video) ?? l10n.recentResume(formatPlaybackTime(at));
}

/// One unfinished video under Continue watching. Click plays;
/// right-click opens the same menu as a History row.
class RecentVideoCard extends ConsumerStatefulWidget {
  /// Creates the card for [video].
  const RecentVideoCard({required this.video, super.key});

  /// The video shown.
  final RecentVideo video;

  @override
  ConsumerState<RecentVideoCard> createState() => _RecentVideoCardState();
}

class _RecentVideoCardState extends ConsumerState<RecentVideoCard> {
  final _menu = MenuController();
  bool _hover = false;

  RecentVideo get video => widget.video;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final when = video.lastPlayed;
    final caption = recentCaption(
      l10n,
      video,
      lastWatched: when == null ? null : lastWatchedLabel(context, when),
    );
    final chip = recentChip(l10n, video);
    final label = [video.displayTitle, ?chip, if (caption.isNotEmpty) caption];
    return Semantics(
      button: true,
      label: label.join(', '),
      excludeSemantics: true,
      child: LumeContextMenu(
        controller: _menu,
        entries: videoActions(context, ref, video),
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
                  VideoFrame(video: video, chip: chip, hover: _hover),
                  const SizedBox(height: LumeSpacing.sm),
                  Text(
                    video.displayTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LumeType.bodyStrong.copyWith(
                      color: context.lume.textPrimary,
                    ),
                  ),
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: LumeType.caption.copyWith(
                      color: context.lume.textSecondary,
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

/// A 16:9 thumbnail with its progress bar, dimmed when the file is gone.
/// An unfinished video says how much is left in a [chip]; on [hover] a
/// play button shows what a click does.
class VideoFrame extends StatelessWidget {
  /// Creates the frame of [video].
  const VideoFrame({
    required this.video,
    this.chip,
    this.hover = false,
    this.fallback,
    super.key,
  });

  /// The video.
  final RecentVideo video;

  /// Time left, shown over the frame's corner.
  final String? chip;

  /// Whether the pointer is over the card.
  final bool hover;

  /// Shown until the video has a frame of its own (V-07).
  final Widget? fallback;

  @override
  Widget build(BuildContext context) {
    final chip = this.chip;
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(LumeRadius.md),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: video.missing ? 0.35 : 1,
              child: VideoThumbnail(video: video, fallback: fallback),
            ),
            if (video.missing)
              Center(
                child: Icon(
                  LumeIcons.fileWarning,
                  size: LumeSizes.dropZoneIcon,
                  color: context.lume.textSecondary,
                ),
              )
            else ...[
              if (hover)
                Center(
                  child: Container(
                    width: LumeRecent.hoverPlay,
                    height: LumeRecent.hoverPlay,
                    decoration: BoxDecoration(
                      color: context.lume.accent,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      LumeIcons.play,
                      size: 20,
                      color: context.lume.onAccent,
                    ),
                  ),
                ),
              if (chip != null)
                Positioned(
                  right: LumeSpacing.sm,
                  bottom: LumeSpacing.sm + LumeSizes.recentProgress,
                  child: _Chip(chip),
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: _Progress(
                  value: video.progress,
                  watched: video.completed,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Time left, in small white text on a dark pill over the frame.
class _Chip extends StatelessWidget {
  const _Chip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: LumeRecent.chipScrim,
      borderRadius: BorderRadius.circular(LumeRadius.sm),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: LumeSpacing.xs + 2,
        vertical: 1,
      ),
      child: Text(
        text,
        style: LumeType.caption.copyWith(color: LumeRecent.chipText),
      ),
    ),
  );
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
