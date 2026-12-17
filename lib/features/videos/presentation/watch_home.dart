import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/application/recent_groups.dart';
import 'package:lume/features/home/presentation/recent_videos.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/videos/application/library_videos.dart';
import 'package:lume/features/videos/application/shows.dart';
import 'package:lume/features/videos/application/watch_home.dart';
import 'package:lume/features/videos/presentation/library_grid.dart';
import 'package:lume/features/videos/presentation/shows_page.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Where the History page lives (V-09).
const historyPath = '/home/history';

/// Watch home (V-09): what to watch now. Continue watching, the next
/// episode of each show being watched, and what the folders gained
/// lately, each in one row of even cards. Everything played is behind
/// History.
class WatchHome extends ConsumerWidget {
  /// Creates Watch home from the played [videos] and the [library].
  const WatchHome({required this.videos, required this.library, super.key});

  /// Every video played, newest first.
  final List<RecentVideo> videos;

  /// Every video in the video folders.
  final List<LibraryVideo> library;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final cont = groupRecent(videos).continueWatching;
    final next = nextEpisodes(groupShows(library));
    final added = addedLately(library);
    final link = TextButton.styleFrom(
      foregroundColor: context.lume.textPrimary,
      textStyle: LumeType.bodyStrong,
    );
    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: l10n.watchTitle,
            actions: [
              TextButton.icon(
                key: const Key('watch-history'),
                onPressed: () => context.go(historyPath),
                icon: const Icon(LumeIcons.history, size: 18),
                label: Text(l10n.historyTitle),
                style: link,
              ),
              const SizedBox(width: LumeSpacing.sm),
              TextButton.icon(
                onPressed: () => pickAndOpenFiles(context, ref),
                icon: const Icon(LumeIcons.folderOpen, size: 18),
                label: Text(
                  '${l10n.homeOpenFile} '
                  '${l10n.homeOpenShortcut(openFileShortcutLabel(l10n))}',
                ),
                style: link,
              ),
            ],
          ),
          const SizedBox(height: LumeLayout.headerGap),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final width = box.maxWidth;
                final sections = [
                  if (cont.isNotEmpty)
                    _Section(
                      key: const Key('watch-continue'),
                      title: l10n.recentContinue,
                      row: EvenCardRow(
                        width: width,
                        children: [
                          for (final v in cont)
                            RecentVideoCard(
                              key: ValueKey(v.mediaKey),
                              video: v,
                            ),
                        ],
                      ),
                    ),
                  if (next.isNotEmpty)
                    _Section(
                      key: const Key('watch-next'),
                      title: l10n.watchNextEpisode,
                      row: EvenCardRow(
                        width: width,
                        children: [
                          for (final n in next)
                            LibraryCard(
                              key: ValueKey('next-${n.episode.item.id}'),
                              video: n.episode,
                              art: ShowArt(show: n.show),
                              caption: [
                                episodeLabel(l10n, n.episode),
                                if (n.newSeason)
                                  l10n.watchNextSeason
                                else
                                  l10n.watchNewEpisode,
                              ].join(' · '),
                            ),
                        ],
                      ),
                    ),
                  if (added.isNotEmpty)
                    _Section(
                      key: const Key('watch-added'),
                      title: l10n.watchAddedLately,
                      row: EvenCardRow(
                        width: width,
                        children: [
                          for (final v in added)
                            LibraryCard(
                              key: ValueKey('added-${v.item.id}'),
                              video: v,
                              caption: v.item.kind == 'episode'
                                  ? episodeLabel(l10n, v)
                                  : null,
                            ),
                        ],
                      ),
                    ),
                ];
                return ListView(
                  key: const PageStorageKey('watch-home'),
                  padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
                  children: [
                    if (sections.isEmpty)
                      Text(
                        l10n.watchCaughtUp,
                        key: const Key('watch-caught-up'),
                        style: LumeType.body.copyWith(
                          color: context.lume.textSecondary,
                        ),
                      ),
                    for (final (i, s) in sections.indexed) ...[
                      if (i > 0) const SizedBox(height: LumeSpacing.xxl),
                      s,
                    ],
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// A heading over one row of cards.
class _Section extends StatelessWidget {
  const _Section({required this.title, required this.row, super.key});

  final String title;
  final Widget row;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: LumeSpacing.md),
        child: Text(
          title,
          style: LumeType.title.copyWith(color: context.lume.textPrimary),
        ),
      ),
      row,
    ],
  );
}
