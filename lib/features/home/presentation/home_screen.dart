import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/presentation/recent_videos.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/open_files/presentation/file_drop_target.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/videos/application/library_videos.dart';
import 'package:lume/features/videos/presentation/watch_home.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Home (docs/07 — Home, D-11, V-09): Watch home once the video folders
/// hold videos; Recent, with History on the same page, while they hold
/// none; a short welcome on first run. The whole page takes dropped
/// files; while files hover, its edges glow and it says what a drop does.
class HomeScreen extends ConsumerWidget {
  /// Creates the Home screen.
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentControllerProvider);
    final libraryState = ref.watch(libraryVideosProvider);
    final videos = recent.value ?? const <RecentVideo>[];
    final library = libraryState.value ?? const <LibraryVideo>[];
    return Scaffold(
      body: FileDropTarget(
        builder: (context, dragging) {
          if ((!recent.hasValue && recent.isLoading) ||
              (!libraryState.hasValue && libraryState.isLoading)) {
            return const SizedBox.shrink();
          }
          return Stack(
            children: [
              if (library.isNotEmpty)
                WatchHome(videos: videos, library: library)
              else if (videos.isEmpty)
                const HomeWelcome()
              else
                RecentVideos(videos: videos),
              if (dragging) const Positioned.fill(child: DropGlow()),
            ],
          );
        },
      ),
    );
  }
}

/// History (V-09): every video played, by day, with its filter and
/// search. Watch home links here.
class HistoryScreen extends ConsumerWidget {
  /// Creates the History page.
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentControllerProvider);
    return Scaffold(
      body: recent.hasValue
          ? RecentVideos(videos: recent.value!, historyOnly: true)
          : const SizedBox.shrink(),
    );
  }
}

/// First run, before anything has played: what Lume does, left-aligned
/// like every page, with Open file and Add music folder as plain text
/// buttons. No box: the whole page is the drop target.
class HomeWelcome extends ConsumerWidget {
  /// Creates the welcome.
  const HomeWelcome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final secondary = LumeType.body.copyWith(color: context.lume.textSecondary);
    final link = TextButton.styleFrom(
      foregroundColor: context.lume.textPrimary,
      textStyle: LumeType.bodyStrong,
      padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.sm),
    );
    return PageFrame(
      child: ListView(
        children: [
          const SizedBox(height: LumeSpacing.xxxl),
          ReadingWidth(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.homeWelcome,
                  style: LumeType.display.copyWith(
                    color: context.lume.textPrimary,
                  ),
                ),
                const SizedBox(height: LumeSpacing.md),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: LumeSpacing.xs,
                  children: [
                    Transform.translate(
                      offset: const Offset(-LumeSpacing.sm, 0),
                      child: TextButton(
                        key: const Key('home-open-file'),
                        style: link,
                        onPressed: () => pickAndOpenFiles(context, ref),
                        child: Text(l10n.homeOpenFile),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(-LumeSpacing.lg, 0),
                      child: Text(
                        l10n.homeOpenShortcut(openFileShortcutLabel(l10n)),
                        style: secondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: LumeSpacing.xxl),
                Text(l10n.homeWelcomeMusic, style: secondary),
                Transform.translate(
                  offset: const Offset(-LumeSpacing.sm, 0),
                  child: TextButton(
                    key: const Key('home-add-music'),
                    style: link,
                    onPressed: () async {
                      await addFolder(context, ref);
                      if (context.mounted) context.go('/music');
                    },
                    child: Text(l10n.homeAddMusicFolder),
                  ),
                ),
                if (kDebugMode) ...[
                  const SizedBox(height: LumeSpacing.xxl),
                  OutlinedButton(
                    onPressed: () => context.go('/spike'),
                    child: const Text('Open /spike (P0-04)'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// What Home shows while files hover over it: a glow along its edges
/// and one line, not a box to aim at.
class DropGlow extends StatelessWidget {
  /// Creates the glow.
  const DropGlow({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accent = context.lume.accent;
    return IgnorePointer(
      child: DecoratedBox(
        key: const Key('home-drop-glow'),
        decoration: BoxDecoration(
          color: context.lume.surface.withValues(alpha: 0.85),
          border: Border.all(color: accent, width: LumeSizes.dropZoneBorder),
          gradient: RadialGradient(
            radius: 1.1,
            colors: [
              accent.withValues(alpha: 0),
              accent.withValues(alpha: 0.14),
            ],
            stops: const [0.55, 1],
          ),
        ),
        child: Padding(
          padding: LumeLayout.pagePadding.copyWith(top: LumeSpacing.xxxl),
          child: Align(
            alignment: Alignment.topLeft,
            child: Text(
              l10n.homeDropRelease,
              style: LumeType.display.copyWith(color: context.lume.textPrimary),
            ),
          ),
        ),
      ),
    );
  }
}
