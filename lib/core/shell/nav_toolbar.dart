import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/shell/nav_history.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The slim bar over every library page (D-05): Back and Forward, then
/// the trail to a detail page ("Albums › Dry Season").
class NavToolbar extends ConsumerWidget {
  const NavToolbar({required this.currentPath, super.key});

  final String currentPath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    ref.watch(navHistoryProvider);
    final history = ref.read(navHistoryProvider.notifier);
    final trail = _trail(context, ref, currentPath);
    return SizedBox(
      height: LumeLayout.toolbarHeight,
      child: Padding(
        padding: const EdgeInsets.only(
          left: LumeLayout.gutter - LumeSpacing.sm,
          right: LumeLayout.gutter,
        ),
        child: Row(
          children: [
            _Arrow(
              key: const Key('nav-back'),
              icon: LucideIcons.chevronLeft,
              tooltip: l10n.navBack,
              onPressed: history.canGoBack
                  ? () => stepHistory(ref, context, -1)
                  : null,
            ),
            _Arrow(
              key: const Key('nav-forward'),
              icon: LucideIcons.chevronRight,
              tooltip: l10n.navForward,
              onPressed: history.canGoForward
                  ? () => stepHistory(ref, context, 1)
                  : null,
            ),
            const SizedBox(width: LumeSpacing.md),
            for (final (index, step) in trail.indexed) ...[
              if (index > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: LumeSpacing.xs,
                  ),
                  child: Icon(
                    LucideIcons.chevronRight,
                    size: 12,
                    color: context.lume.textTertiary,
                  ),
                ),
              Flexible(
                child: _TrailStep(
                  label: step.label,
                  last: index == trail.length - 1,
                  onTap: step.onTap,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The trail to a detail page; empty on a top-level page, whose own
  /// header names it.
  static List<({String label, VoidCallback? onTap})> _trail(
    BuildContext context,
    WidgetRef ref,
    String path,
  ) {
    final l10n = AppLocalizations.of(context);
    final segments = Uri.parse(path).pathSegments;
    if (segments.length < 2 || segments.first != 'music') return const [];
    void section(int tab) {
      ref.read(musicTabProvider.notifier).select(tab);
      context.go('/music');
    }

    final id = segments.length > 2 ? int.tryParse(segments[2]) : null;
    switch (segments[1]) {
      case 'album' when id != null:
        final title = ref.watch(albumSummaryProvider(id)).value?.title;
        return [
          (label: l10n.musicTabAlbums, onTap: () => section(1)),
          if (title != null) (label: title, onTap: null),
        ];
      case 'artist' when id != null:
        final name = ref.watch(artistSummaryProvider(id)).value?.name;
        return [
          (label: l10n.musicTabArtists, onTap: () => section(2)),
          if (name != null) (label: name, onTap: null),
        ];
      case 'playlist' when id != null:
        final playlists = ref.watch(playlistListProvider).value ?? const [];
        final name = playlists.where((p) => p.id == id).firstOrNull?.name;
        return [
          (label: l10n.musicTabPlaylists, onTap: () => section(3)),
          if (name != null) (label: name, onTap: null),
        ];
      case 'queue':
        return [(label: l10n.queueTitle, onTap: null)];
    }
    return const [];
  }
}

class _Arrow extends StatelessWidget {
  const _Arrow({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    iconSize: 18,
    color: context.lume.textPrimary,
    disabledColor: context.lume.textTertiary,
    icon: Icon(icon),
    onPressed: onPressed,
  );
}

class _TrailStep extends StatelessWidget {
  const _TrailStep({required this.label, required this.last, this.onTap});

  final String label;
  final bool last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: LumeType.body.copyWith(
        color: last ? context.lume.textPrimary : context.lume.textSecondary,
      ),
    );
    if (onTap == null) return text;
    final radius = BorderRadius.circular(LumeRadius.sm);
    return FocusRing(
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: LumeSpacing.xs,
            vertical: LumeSpacing.xs,
          ),
          child: text,
        ),
      ),
    );
  }
}

/// Alt+← and Alt+→ (⌘[ and ⌘] on macOS too), and the mouse's back and
/// forward buttons, step through the history.
class HistoryShortcuts extends ConsumerWidget {
  const HistoryShortcuts({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): () =>
            stepHistory(ref, context, -1),
        const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): () =>
            stepHistory(ref, context, 1),
        if (mac) ...{
          const SingleActivator(
            LogicalKeyboardKey.bracketLeft,
            meta: true,
          ): () =>
              stepHistory(ref, context, -1),
          const SingleActivator(
            LogicalKeyboardKey.bracketRight,
            meta: true,
          ): () =>
              stepHistory(ref, context, 1),
        },
      },
      child: Listener(
        onPointerDown: (event) {
          if (event.buttons & kBackMouseButton != 0) {
            stepHistory(ref, context, -1);
          } else if (event.buttons & kForwardMouseButton != 0) {
            stepHistory(ref, context, 1);
          }
        },
        child: child,
      ),
    );
  }
}
