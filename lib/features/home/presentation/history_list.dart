import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/application/recent_groups.dart';
import 'package:lume/features/home/presentation/video_actions.dart';
import 'package:lume/features/home/presentation/video_labels.dart';
import 'package:lume/features/home/presentation/video_thumbnail.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Which History columns fit [width] (V-04): Length goes first, then
/// Last watched, so the title always has room.
({bool lastWatched, bool length}) historyColumns(double width) => (
  lastWatched: width >= LumeHistory.lastWatchedFrom,
  length: width >= LumeHistory.lengthFrom,
);

/// History's heading row: the title, the filter and the search box.
class HistoryHeader extends StatelessWidget {
  /// Creates the heading.
  const HistoryHeader({
    required this.filter,
    required this.onFilter,
    required this.search,
    this.showTitle = true,
    super.key,
  });

  /// Whether the "History" heading shows; off on the History page,
  /// whose own header says it (V-09).
  final bool showTitle;

  /// The chosen filter.
  final HistoryFilter filter;

  /// Picks a filter.
  final ValueChanged<HistoryFilter> onFilter;

  /// The search box's text.
  final TextEditingController search;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: LumeSpacing.lg,
      runSpacing: LumeSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Wrap(
          spacing: LumeSpacing.lg,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (showTitle)
              Text(
                l10n.historyTitle,
                style: LumeType.title.copyWith(color: context.lume.textPrimary),
              ),
            SegmentedButton<HistoryFilter>(
              key: const Key('history-filter'),
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: HistoryFilter.all,
                  label: Text(l10n.historyAll),
                ),
                ButtonSegment(
                  value: HistoryFilter.inProgress,
                  label: Text(l10n.historyInProgress),
                ),
                ButtonSegment(
                  value: HistoryFilter.watched,
                  label: Text(l10n.historyWatched),
                ),
              ],
              selected: {filter},
              onSelectionChanged: (s) => onFilter(s.single),
            ),
          ],
        ),
        SizedBox(
          width: LumeHistory.searchWidth,
          child: TextField(
            key: const Key('history-search'),
            controller: search,
            style: LumeType.body.copyWith(color: context.lume.textPrimary),
            decoration: InputDecoration(
              isDense: true,
              hintText: l10n.historySearch,
              prefixIcon: const Icon(LumeIcons.search, size: 16),
              prefixIconConstraints: const BoxConstraints(minWidth: 36),
            ),
          ),
        ),
      ],
    );
  }
}

/// The small column headings over History's rows.
class HistoryColumnLabels extends StatelessWidget {
  /// Creates the labels for a list [width] wide.
  const HistoryColumnLabels({required this.width, super.key});

  /// The list's width, which decides the columns.
  final double width;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cols = historyColumns(width);
    final style = LumeType.caption.copyWith(color: context.lume.textTertiary);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: LumeHistory.rowPadding,
        vertical: LumeSpacing.sm,
      ),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.lume.divider)),
      ),
      child: Row(
        children: [
          const Spacer(),
          SizedBox(
            width: LumeHistory.progressWidth,
            child: Text(l10n.historyProgress, style: style),
          ),
          if (cols.lastWatched)
            SizedBox(
              width: LumeHistory.lastWatchedWidth,
              child: Text(l10n.historyLastWatched, style: style),
            ),
          if (cols.length)
            SizedBox(
              width: LumeHistory.lengthWidth,
              child: Text(l10n.historyLength, style: style),
            ),
          const SizedBox(width: LumeHistory.actionsWidth),
        ],
      ),
    );
  }
}

/// A day group's heading: "Today", "Yesterday", "Earlier this week".
class HistoryDayHeading extends StatelessWidget {
  /// Creates the heading for [day].
  const HistoryDayHeading(this.day, {super.key});

  /// The group.
  final HistoryDay day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        LumeHistory.rowPadding,
        LumeSpacing.lg,
        0,
        LumeSpacing.xs,
      ),
      child: Text(
        switch (day) {
          HistoryDay.today => l10n.historyToday,
          HistoryDay.yesterday => l10n.historyYesterday,
          HistoryDay.thisWeek => l10n.historyThisWeek,
          HistoryDay.older => l10n.historyOlder,
        },
        style: LumeType.caption.copyWith(
          color: context.lume.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// One played video in History: thumbnail, title, progress, when, how
/// long, and on hover Play and ⋯. Click plays; right-click opens the
/// same menu as ⋯.
class HistoryRow extends ConsumerStatefulWidget {
  /// Creates the row for [video] in a list [width] wide.
  const HistoryRow({required this.video, required this.width, super.key});

  /// The video shown.
  final RecentVideo video;

  /// The list's width, which decides the columns.
  final double width;

  @override
  ConsumerState<HistoryRow> createState() => _HistoryRowState();
}

class _HistoryRowState extends ConsumerState<HistoryRow> {
  final _menu = MenuController();
  bool _hover = false;
  bool _focus = false;

  RecentVideo get video => widget.video;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cols = historyColumns(widget.width);
    final detail = videoDetail(l10n, video.name);
    final when = video.lastPlayed;
    final length = videoLength(l10n, video.duration);
    final secondary = LumeType.body.copyWith(
      color: context.lume.textSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final showActions = _hover || _focus;
    final entries = videoActions(context, ref, video);
    return Semantics(
      button: true,
      label: [video.displayTitle, ?detail].join(', '),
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
              hoverColor: context.lume.controlHover,
              onTap: () => playRecentVideo(context, ref, video),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: LumeHistory.rowPadding,
                  vertical: LumeSpacing.xs + 2,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: LumeHistory.thumbWidth,
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(LumeRadius.sm),
                          child: Opacity(
                            opacity: video.missing ? 0.35 : 1,
                            child: VideoThumbnail(video: video, iconSize: 18),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: LumeSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            video.displayTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LumeType.bodyStrong.copyWith(
                              color: context.lume.textPrimary,
                            ),
                          ),
                          if (detail != null)
                            Text(
                              detail,
                              maxLines: 1,
                              style: LumeType.caption.copyWith(
                                color: context.lume.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: LumeSpacing.md),
                    SizedBox(
                      width: LumeHistory.progressWidth,
                      child: _ProgressCell(video: video),
                    ),
                    if (cols.lastWatched)
                      SizedBox(
                        width: LumeHistory.lastWatchedWidth,
                        child: Text(
                          when == null ? '' : historyTime(context, when),
                          style: secondary,
                        ),
                      ),
                    if (cols.length)
                      SizedBox(
                        width: LumeHistory.lengthWidth,
                        child: Text(length ?? '', style: secondary),
                      ),
                    SizedBox(
                      width: LumeHistory.actionsWidth,
                      child: Opacity(
                        opacity: showActions ? 1 : 0,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (!video.missing)
                              IconButton(
                                key: Key('history-play-${video.mediaKey}'),
                                tooltip: l10n.historyPlay(video.displayTitle),
                                onPressed: () =>
                                    playRecentVideo(context, ref, video),
                                style: IconButton.styleFrom(
                                  backgroundColor: context.lume.accent,
                                  foregroundColor: context.lume.onAccent,
                                  fixedSize: const Size.square(32),
                                  minimumSize: const Size.square(32),
                                  padding: EdgeInsets.zero,
                                ),
                                icon: const Icon(LumeIcons.play, size: 14),
                              ),
                            LumeMenuButton(
                              key: Key('history-more-${video.mediaKey}'),
                              entries: entries,
                              tooltip: l10n.historyMore(video.displayTitle),
                              icon: const Icon(LumeIcons.ellipsis, size: 18),
                            ),
                          ],
                        ),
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

/// How far into a video: a bar and percent, "Watched", "Not started" or
/// "File not found".
class _ProgressCell extends StatelessWidget {
  const _ProgressCell({required this.video});

  final RecentVideo video;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final quiet = LumeType.body.copyWith(color: context.lume.textTertiary);
    if (video.missing) return Text(l10n.recentMissing, style: quiet);
    if (video.completed) {
      return Row(
        children: [
          Icon(LumeIcons.check, size: 16, color: context.lume.textSecondary),
          const SizedBox(width: LumeSpacing.xs),
          Text(
            l10n.recentWatched,
            style: LumeType.body.copyWith(color: context.lume.textSecondary),
          ),
        ],
      );
    }
    final value = video.progress;
    if (value <= 0) return Text(l10n.historyNotStarted, style: quiet);
    return Row(
      children: [
        SizedBox(
          width: LumeHistory.barWidth,
          height: LumeHistory.barHeight,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(LumeHistory.barHeight),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: context.lume.progressTrack),
                FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value,
                  child: ColoredBox(color: context.lume.accent),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: LumeSpacing.sm),
        Text(
          '${(value * 100).round()}%',
          style: LumeType.body.copyWith(
            color: context.lume.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
