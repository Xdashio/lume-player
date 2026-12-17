import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Recent on Home: a heading with "Open file" over a grid of cards
/// (docs/07 — Home).
class RecentVideos extends ConsumerWidget {
  /// Creates the Recent section for [videos], newest first.
  const RecentVideos({required this.videos, super.key});

  /// The videos to show.
  final List<RecentVideo> videos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        LumeSpacing.xxxl,
        LumeSpacing.xxl,
        LumeSpacing.xxxl,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.homeRecent,
                  style: LumeType.titleL.copyWith(
                    color: context.lume.textPrimary,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => pickAndOpenFiles(context, ref),
                icon: const Icon(LucideIcons.folderOpen, size: 18),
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
          const SizedBox(height: LumeSpacing.lg),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                const gap = LumeSpacing.lg;
                final columns =
                    ((constraints.maxWidth + gap) /
                            (LumeSizes.recentCardMaxWidth + gap))
                        .ceil()
                        .clamp(1, 12);
                final cardWidth =
                    (constraints.maxWidth - gap * (columns - 1)) / columns;
                return GridView.builder(
                  padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: gap,
                    mainAxisSpacing: LumeSpacing.xl,
                    mainAxisExtent:
                        cardWidth * 9 / 16 + LumeSizes.recentCardText,
                  ),
                  itemCount: videos.length,
                  itemBuilder: (context, index) =>
                      RecentVideoCard(video: videos[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// What a Recent card's caption says: "Resume 1:02:13", "Watched" or
/// "Play".
String recentCaption(AppLocalizations l10n, RecentVideo video) {
  if (video.missing) return l10n.recentMissing;
  if (video.completed) return l10n.recentWatched;
  final at = video.resumeAt;
  if (at != null) return l10n.recentResume(formatPlaybackTime(at));
  return l10n.recentPlay;
}

/// The right-click menu choices on a Recent card.
enum RecentMenuAction {
  /// Take the video off Recent.
  remove,

  /// Show the file in its folder.
  showInFolder,
}

/// One Recent card: thumbnail with a progress bar, title and where it
/// resumes. Click plays; right-click → Remove from recent, Show in folder.
class RecentVideoCard extends ConsumerWidget {
  /// Creates the card for [video].
  const RecentVideoCard({required this.video, super.key});

  /// The video shown.
  final RecentVideo video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final caption = recentCaption(l10n, video);
    return Semantics(
      button: true,
      label: '${video.title}, $caption',
      excludeSemantics: true,
      child: GestureDetector(
        onSecondaryTapUp: (details) =>
            unawaited(_showMenu(context, ref, details.globalPosition)),
        child: FocusRing(
          borderRadius: BorderRadius.circular(LumeRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(LumeRadius.md),
            hoverColor: context.lume.controlHover,
            onTap: video.missing
                ? () => _explainMissing(context, ref)
                : () => openDroppedFiles(context, ref, [video.path]),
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
                        Opacity(
                          opacity: video.missing ? 0.35 : 1,
                          child: _Thumbnail(video: video),
                        ),
                        if (video.missing)
                          Center(
                            child: Icon(
                              LucideIcons.fileWarning,
                              size: LumeSizes.dropZoneIcon,
                              color: context.lume.textSecondary,
                            ),
                          )
                        else
                          Align(
                            alignment: Alignment.bottomCenter,
                            child: _Progress(value: video.progress),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: LumeSpacing.sm),
                Text(
                  video.title,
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

  /// A missing file can't play: say so, and offer to take it off Recent.
  void _explainMissing(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(recentControllerProvider.notifier);
    unawaited(
      showToast(
        context,
        l10n.recentMissingToast(video.title),
        actions: [
          (
            label: l10n.recentRemoveShort,
            onPressed: () => unawaited(controller.remove(video.mediaKey)),
          ),
        ],
      ),
    );
  }

  Future<void> _showMenu(
    BuildContext context,
    WidgetRef ref,
    Offset position,
  ) async {
    final l10n = AppLocalizations.of(context);
    final overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final choice = await showMenu<RecentMenuAction>(
      context: context,
      color: context.lume.panel,
      position: RelativeRect.fromRect(
        position & Size.zero,
        Offset.zero & overlay.size,
      ),
      items: [
        PopupMenuItem(
          value: RecentMenuAction.remove,
          child: Text(l10n.recentRemove, style: LumeType.body),
        ),
        PopupMenuItem(
          value: RecentMenuAction.showInFolder,
          child: Text(l10n.recentShowInFolder, style: LumeType.body),
        ),
      ],
    );
    if (choice == null || !context.mounted) return;
    final controller = ref.read(recentControllerProvider.notifier);
    switch (choice) {
      case RecentMenuAction.remove:
        await controller.remove(video.mediaKey);
      case RecentMenuAction.showInFolder:
        final shown = await controller.showInFolder(video.path);
        if (!shown && context.mounted) {
          unawaited(showToast(context, l10n.recentRevealFailed));
        }
    }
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
          LucideIcons.film,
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
  const _Progress({required this.value});

  final double value;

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
            child: ColoredBox(color: context.lume.accent),
          ),
        ],
      ),
    );
  }
}
