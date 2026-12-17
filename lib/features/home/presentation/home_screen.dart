import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_mark.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/presentation/recent_videos.dart';
import 'package:lume/features/open_files/presentation/file_drop_target.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Home: Recent videos, "Open file" and a drop zone (docs/07 — Home).
///
/// With nothing played yet, Home is the big drop zone. The whole screen
/// takes dropped files either way.
class HomeScreen extends ConsumerWidget {
  /// Creates the Home screen.
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentControllerProvider);
    final videos = recent.value ?? const <RecentVideo>[];
    return Scaffold(
      body: FileDropTarget(
        builder: (context, dragging) {
          if (!recent.hasValue && recent.isLoading) {
            return const SizedBox.shrink();
          }
          if (videos.isEmpty) return _EmptyHome(dragging: dragging);
          return Stack(
            children: [
              RecentVideos(videos: videos),
              if (dragging)
                Positioned.fill(
                  child: ColoredBox(
                    color: context.lume.surface,
                    child: Center(child: HomeDropZone(dragging: dragging)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _EmptyHome extends StatelessWidget {
  const _EmptyHome({required this.dragging});

  final bool dragging;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HomeDropZone(dragging: dragging),
          if (kDebugMode) ...[
            const SizedBox(height: LumeSpacing.lg),
            OutlinedButton(
              onPressed: () => context.go('/spike'),
              child: const Text('Open /spike (P0-04)'),
            ),
          ],
        ],
      ),
    );
  }
}

/// The big empty-state drop zone: "Drop a video here or **Open file**
/// (Ctrl+O)". Lights up while files are dragged over Home.
class HomeDropZone extends ConsumerWidget {
  /// Creates the drop zone; [dragging] lights it up.
  const HomeDropZone({required this.dragging, super.key});

  /// Whether files are being dragged over Home.
  final bool dragging;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final duration = LumeMotion.durationOf(context, LumeMotion.fast);
    final secondary = LumeType.body.copyWith(color: context.lume.textSecondary);

    return AnimatedContainer(
      duration: duration,
      curve: LumeMotion.fastCurve,
      width: LumeSizes.dropZoneWidth,
      height: LumeSizes.dropZoneHeight,
      decoration: BoxDecoration(
        color: dragging ? context.lume.accentMuted : context.lume.surface,
        borderRadius: BorderRadius.circular(LumeRadius.lg),
        border: Border.all(
          color: dragging ? context.lume.accent : context.lume.divider,
          width: LumeSizes.dropZoneBorder,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LumeMark.glyph(
            size: LumeSizes.emptyMark,
            color: dragging ? context.lume.accent : context.lume.textTertiary,
          ),
          const SizedBox(height: LumeSpacing.lg),
          if (dragging)
            Text(
              l10n.homeDropRelease,
              style: LumeType.title.copyWith(color: context.lume.textPrimary),
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: LumeSpacing.xs,
              children: [
                Text(l10n.homeDropPrompt, style: secondary),
                TextButton(
                  onPressed: () => pickAndOpenFiles(context, ref),
                  child: Text(
                    l10n.homeOpenFile,
                    style: LumeType.bodyStrong.copyWith(
                      color: context.lume.textPrimary,
                      decoration: TextDecoration.underline,
                      decorationColor: context.lume.textTertiary,
                    ),
                  ),
                ),
                Text(
                  l10n.homeOpenShortcut(openFileShortcutLabel(l10n)),
                  style: secondary,
                ),
              ],
            ),
        ],
      ),
    );
  }
}
