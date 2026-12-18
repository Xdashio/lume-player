import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/application/recent_groups.dart';
import 'package:lume/features/home/presentation/video_labels.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

export 'video_labels.dart';

/// Recent on Home (docs/07 — Home, D-11, V-03): the unfinished videos
/// first in one row of even cards, then everything else in a grid that
/// adds columns as the window widens, with a show's episodes stacked into
/// one card.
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

/// Unfinished videos in one row of even cards (V-03): as many as fit
/// at [LumeRecent.continueMinCard] or wider, newest first.
class _ContinueWatching extends StatelessWidget {
  const _ContinueWatching({required this.videos, required this.width});

  final List<RecentVideo> videos;
  final double width;

  @override
  Widget build(BuildContext context) {
    const gap = LumeRecent.continueGap;
    final fit = ((width + gap) / (LumeRecent.continueMinCard + gap))
        .floor()
        .clamp(1, continueWatchingMax);
    final cardWidth = (width - gap * (fit - 1)) / fit;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (i, v) in videos.take(fit).indexed) ...[
          if (i > 0) const SizedBox(width: gap),
          SizedBox(
            width: cardWidth,
            child: RecentVideoCard(key: ValueKey(v.mediaKey), video: v),
          ),
        ],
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

/// One video on Recent. Click plays; right-click: Remove from recent,
/// Show in folder.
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
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Frame(video: video, chip: chip, hover: _hover),
        const SizedBox(height: LumeSpacing.sm),
        Text(
          video.displayTitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: LumeType.bodyStrong.copyWith(color: context.lume.textPrimary),
        ),
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: LumeType.caption.copyWith(color: context.lume.textSecondary),
        ),
      ],
    );
    final label = [video.displayTitle, ?chip, if (caption.isNotEmpty) caption];
    return Semantics(
      button: true,
      label: label.join(', '),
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
        child: MouseRegion(
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: FocusRing(
            borderRadius: BorderRadius.circular(LumeRadius.md),
            child: InkWell(
              borderRadius: BorderRadius.circular(LumeRadius.md),
              hoverColor: Colors.transparent,
              onTap: video.missing
                  ? () => _explainMissing(context, ref)
                  : () => openDroppedFiles(context, ref, [video.path]),
              child: body,
            ),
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
/// An unfinished video says how much is left in a [chip]; on [hover] a
/// play button shows what a click does.
class _Frame extends StatelessWidget {
  const _Frame({required this.video, this.chip, this.hover = false});

  final RecentVideo video;
  final String? chip;
  final bool hover;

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
