import 'dart:async';

import 'package:flutter/foundation.dart';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/lume_mark.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/presentation/song_actions.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/features/playlists/presentation/playlists_tab.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// Whether the sidebar is open on a window narrower than
/// [LumeSidebar.autoCollapseBelow]. Not saved: a narrow window starts
/// collapsed every time.
class SidebarNarrowOpen extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
}

final sidebarNarrowOpenProvider = NotifierProvider<SidebarNarrowOpen, bool>(
  SidebarNarrowOpen.new,
);

/// Whether the sidebar shows collapsed in a window [windowWidth] wide.
bool sidebarCollapsed(WidgetRef ref, double windowWidth) {
  if (windowWidth < LumeSidebar.autoCollapseBelow) {
    return !ref.watch(sidebarNarrowOpenProvider);
  }
  return ref.watch(
    appSettingsControllerProvider.select(
      (s) => s.value?.sidebarCollapsed ?? false,
    ),
  );
}

/// The sidebar toggle and Ctrl+B: on a narrow window it opens the sidebar
/// for now; otherwise it collapses or opens it and remembers that.
void toggleSidebar(WidgetRef ref, double windowWidth) {
  if (windowWidth < LumeSidebar.autoCollapseBelow) {
    ref.read(sidebarNarrowOpenProvider.notifier).toggle();
    return;
  }
  final collapsed =
      ref.read(appSettingsControllerProvider).value?.sidebarCollapsed ?? false;
  unawaited(
    ref
        .read(appSettingsControllerProvider.notifier)
        .setSidebarCollapsed(collapsed: !collapsed),
  );
}

/// The app's sidebar (docs/07 — App shell, D-04): the wordmark, then Watch,
/// Listen and Playlists, with Settings at the foot. Resizable from its
/// right edge, and collapses to icons.
class Sidebar extends ConsumerStatefulWidget {
  /// Creates the sidebar, marking the item for [currentPath].
  const Sidebar({required this.currentPath, super.key});

  /// Path of the active route.
  final String currentPath;

  @override
  ConsumerState<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends ConsumerState<Sidebar> {
  /// The width while the edge is dragged; saved when the drag ends.
  double? _dragWidth;

  double get _savedWidth => ref.watch(
    appSettingsControllerProvider.select(
      (s) => s.value?.sidebarWidth ?? LumeSidebar.width,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final windowWidth = MediaQuery.sizeOf(context).width;
    final collapsed = sidebarCollapsed(ref, windowWidth);
    final width = collapsed
        ? LumeSidebar.collapsedWidth
        : (_dragWidth ?? _savedWidth).clamp(
            LumeSidebar.minWidth,
            LumeSidebar.maxWidth,
          );
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: context.lume.chrome,
        border: Border(right: BorderSide(color: context.lume.divider)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            // Rows' hover ink paints on the nearest Material: without this
            // one it lands under the sidebar's own colour and never shows.
            child: Material(
              type: MaterialType.transparency,
              child: _SidebarContent(
                currentPath: widget.currentPath,
                collapsed: collapsed,
                onToggle: () => toggleSidebar(ref, windowWidth),
              ),
            ),
          ),
          if (!collapsed)
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              width: LumeSidebar.resizeHandle,
              child: _ResizeEdge(
                onDrag: (dx) => setState(
                  () => _dragWidth = ((_dragWidth ?? width) + dx).clamp(
                    LumeSidebar.minWidth,
                    LumeSidebar.maxWidth,
                  ),
                ),
                onEnd: () {
                  final value = _dragWidth;
                  if (value == null) return;
                  unawaited(
                    ref
                        .read(appSettingsControllerProvider.notifier)
                        .setSidebarWidth(value)
                        .then((_) {
                          if (mounted) setState(() => _dragWidth = null);
                        }),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class _ResizeEdge extends StatelessWidget {
  const _ResizeEdge({required this.onDrag, required this.onEnd});

  final ValueChanged<double> onDrag;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).sidebarResize,
    child: MouseRegion(
      cursor: SystemMouseCursors.resizeColumn,
      child: GestureDetector(
        key: const Key('sidebar-resize'),
        behavior: HitTestBehavior.opaque,
        onHorizontalDragUpdate: (details) => onDrag(details.delta.dx),
        onHorizontalDragEnd: (_) => onEnd(),
      ),
    ),
  );
}

class _SidebarContent extends ConsumerWidget {
  const _SidebarContent({
    required this.currentPath,
    required this.collapsed,
    required this.onToggle,
  });

  final String currentPath;
  final bool collapsed;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final tab = ref.watch(musicTabProvider);
    final playlists = ref.watch(playlistListProvider).value ?? const [];
    final onMusic = currentPath == '/music';

    bool under(String path) =>
        currentPath == path || currentPath.startsWith('$path/');

    void openMusic(int index) {
      ref.read(musicTabProvider.notifier).select(index);
      context.go('/music');
    }

    Future<void> newPlaylist() async {
      final created = await createPlaylistFlow(context, ref);
      if (created != null && context.mounted) {
        context.go('/music/playlist/${created.id}');
      }
    }

    final toggle = IconButton(
      key: const Key('sidebar-toggle'),
      tooltip: collapsed ? l10n.sidebarExpand : l10n.sidebarCollapse,
      color: context.lume.textTertiary,
      icon: const Icon(LumeIcons.panelLeft, size: 18),
      onPressed: onToggle,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 64,
          child: collapsed
              ? const Center(child: LumeMark.glyph(size: 30))
              : Padding(
                  padding: const EdgeInsets.only(
                    left: LumeSpacing.xxl,
                    right: LumeSpacing.sm,
                  ),
                  child: Row(
                    children: [const _Wordmark(), const Spacer(), toggle],
                  ),
                ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: LumeSpacing.sm),
            children: [
              _GroupHeading(text: l10n.navWatch, collapsed: collapsed),
              _NavItem(
                icon: LumeIcons.house,
                label: l10n.navHome,
                selected: under('/home'),
                collapsed: collapsed,
                onTap: () => context.go('/home'),
              ),
              _NavItem(
                icon: LumeIcons.filmSlate,
                label: l10n.navMovies,
                selected: under('/videos/movies'),
                collapsed: collapsed,
                onTap: () => context.go('/videos/movies'),
              ),
              _NavItem(
                icon: LumeIcons.television,
                label: l10n.navShows,
                selected: under('/videos/shows'),
                collapsed: collapsed,
                onTap: () => context.go('/videos/shows'),
              ),
              _NavItem(
                icon: LumeIcons.videoCamera,
                label: l10n.navOtherVideos,
                selected: under('/videos/other'),
                collapsed: collapsed,
                onTap: () => context.go('/videos/other'),
              ),
              _GroupHeading(text: l10n.navListen, collapsed: collapsed),
              _NavItem(
                icon: LumeIcons.music2,
                label: l10n.musicTabSongs,
                selected: onMusic && tab == 0,
                collapsed: collapsed,
                onTap: () => openMusic(0),
              ),
              _NavItem(
                icon: LumeIcons.disc3,
                label: l10n.musicTabAlbums,
                selected: (onMusic && tab == 1) || under('/music/album'),
                collapsed: collapsed,
                onTap: () => openMusic(1),
              ),
              _NavItem(
                icon: LumeIcons.micVocal,
                label: l10n.musicTabArtists,
                selected: (onMusic && tab == 2) || under('/music/artist'),
                collapsed: collapsed,
                onTap: () => openMusic(2),
              ),
              _GroupHeading(
                text: l10n.musicTabPlaylists,
                collapsed: collapsed,
                selected: onMusic && tab == 3,
                onTap: () => openMusic(3),
                action: collapsed
                    ? null
                    : IconButton(
                        key: const Key('sidebar-new-playlist'),
                        tooltip: l10n.sidebarNewPlaylist,
                        color: context.lume.textSecondary,
                        iconSize: 16,
                        icon: const Icon(LumeIcons.plus),
                        onPressed: () => unawaited(newPlaylist()),
                      ),
              ),
              // Collapsed, the heading is a hairline: Playlists and New
              // playlist get icons of their own (UX-09).
              if (collapsed) ...[
                _NavItem(
                  key: const Key('sidebar-playlists'),
                  icon: LumeIcons.listMusic,
                  label: l10n.musicTabPlaylists,
                  selected: onMusic && tab == 3,
                  collapsed: true,
                  onTap: () => openMusic(3),
                ),
                _NavItem(
                  key: const Key('sidebar-new-playlist'),
                  icon: LumeIcons.plus,
                  label: l10n.sidebarNewPlaylist,
                  selected: false,
                  collapsed: true,
                  onTap: () => unawaited(newPlaylist()),
                ),
              ],
              for (final playlist in playlists)
                _SongDrop(
                  key: ValueKey('sidebar-drop-${playlist.id}'),
                  onDrop: (tracks) => unawaited(
                    addSongsToPlaylist(
                      context,
                      ref,
                      tracks,
                      playlist.id,
                      playlist.name,
                    ),
                  ),
                  child: _NavItem(
                    key: ValueKey('sidebar-playlist-${playlist.id}'),
                    label: playlist.name,
                    leading: _PlaylistArt(artHashes: playlist.artHashes),
                    selected: currentPath == '/music/playlist/${playlist.id}',
                    collapsed: collapsed,
                    quiet: true,
                    onTap: () => context.go('/music/playlist/${playlist.id}'),
                  ),
                ),
            ],
          ),
        ),
        if (collapsed)
          Padding(
            padding: const EdgeInsets.only(bottom: LumeSpacing.xs),
            child: Center(child: toggle),
          ),
        Padding(
          padding: const EdgeInsets.only(bottom: LumeSpacing.lg),
          child: _NavItem(
            icon: LumeIcons.settings,
            label: l10n.navSettings,
            selected: under('/settings'),
            collapsed: collapsed,
            onTap: () => context.go('/settings'),
          ),
        ),
      ],
    );
  }
}

/// The Lume wordmark at the top of the open sidebar.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) => const LumeWordmark();
}

/// A group's name in small capitals; a hairline when collapsed.
class _GroupHeading extends StatelessWidget {
  const _GroupHeading({
    required this.text,
    required this.collapsed,
    this.selected = false,
    this.onTap,
    this.action,
  });

  final String text;
  final bool collapsed;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    if (collapsed) {
      return Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: LumeSpacing.xl,
          vertical: LumeSpacing.md,
        ),
        child: Divider(height: 1, color: context.lume.divider),
      );
    }
    final label = Text(
      text.toUpperCase(),
      style: LumeType.caption.copyWith(
        color: selected ? context.lume.textPrimary : context.lume.textTertiary,
        letterSpacing: 0.6,
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        LumeSpacing.xxl,
        LumeSpacing.lg,
        LumeSpacing.sm,
        LumeSpacing.xs,
      ),
      child: SizedBox(
        height: 28,
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: onTap == null
                    ? Semantics(header: true, child: label)
                    : Semantics(
                        header: true,
                        button: true,
                        selected: selected,
                        child: FocusRing(
                          borderRadius: BorderRadius.circular(LumeRadius.sm),
                          child: InkWell(
                            onTap: onTap,
                            borderRadius: BorderRadius.circular(LumeRadius.sm),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: LumeSpacing.xs,
                              ),
                              child: label,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            // The heading is all capitals, whose middle sits above the
            // middle of mixed-case text: lift the button's glyph to it.
            if (action case final action?)
              Transform.translate(
                offset: const Offset(0, -LumeSidebar.headingActionLift),
                child: action,
              ),
          ],
        ),
      ),
    );
  }
}

/// A playlist's cover mosaic in small, so each playlist in the sidebar
/// looks like itself (UX-09); a plain square until it has covers.
class _PlaylistArt extends StatelessWidget {
  const _PlaylistArt({required this.artHashes});

  final List<String> artHashes;

  @override
  Widget build(BuildContext context) => CoverMosaic(
    artHashes: artHashes,
    size: LumeSidebar.playlistArt,
    radius: LumeRadius.sm / 2,
    fallback: Container(
      width: LumeSidebar.playlistArt,
      height: LumeSidebar.playlistArt,
      decoration: BoxDecoration(
        // `tile` is the sidebar's own colour in light mode; the divider
        // tint reads as a square in both modes.
        color: context.lume.divider,
        borderRadius: BorderRadius.circular(LumeRadius.sm / 2),
      ),
      child: Icon(
        LumeIcons.listMusic,
        size: 12,
        color: context.lume.textTertiary,
      ),
    ),
  );
}

/// One navigation row. The active row is bold, on the hover fill, with an
/// amber edge bar (the one amber in the sidebar, docs/06).
/// A sidebar playlist that takes songs dragged out of a song list
/// (UX-09b). While songs hover over it, an accent outline shows where they
/// go; the row's own layout doesn't move.
class _SongDrop extends StatelessWidget {
  const _SongDrop({required this.onDrop, required this.child, super.key});

  final void Function(List<Track> tracks) onDrop;
  final Widget child;

  @override
  Widget build(BuildContext context) => DragTarget<SongDrag>(
    onWillAcceptWithDetails: (details) => details.data.tracks.isNotEmpty,
    onAcceptWithDetails: (details) => onDrop(details.data.tracks),
    builder: (context, candidates, _) => Stack(
      children: [
        child,
        if (candidates.isNotEmpty)
          // On the row's own highlight, inside the sidebar's side margin.
          Positioned.fill(
            left: LumeSpacing.sm,
            right: LumeSpacing.sm,
            top: 1,
            bottom: 1,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(LumeRadius.sm),
                  border: Border.all(
                    color: context.lume.accent,
                    width: LumeSizes.focusRing,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.selected,
    required this.collapsed,
    required this.onTap,
    this.icon,
    this.leading,
    this.quiet = false,
    super.key,
  });

  final IconData? icon;
  final Widget? leading;
  final String label;
  final bool selected;
  final bool collapsed;

  /// Secondary text when not selected (playlist names).
  final bool quiet;
  final VoidCallback onTap;

  static const _iconSize = 18.0;

  /// Where every row's label starts: just after an icon's glyph and the
  /// usual gap.
  static final double _textStart =
      LumeSpacing.lg - LumeIcons.inset(_iconSize) + _iconSize + LumeSpacing.md;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(LumeRadius.sm);
    final iconColor = selected
        ? context.lume.accent
        : context.lume.textSecondary;
    final mark =
        leading ??
        Icon(
          selected && icon != null ? LumeIcons.filled(icon!) : icon,
          size: _iconSize,
          color: iconColor,
        );
    final markStart = leading == null
        ? LumeSpacing.lg - LumeIcons.inset(_iconSize)
        : LumeSpacing.lg;
    final row = AnimatedContainer(
      duration: LumeMotion.durationOf(context, LumeMotion.fast),
      curve: LumeMotion.fastCurve,
      height: LumeSidebar.item,
      decoration: BoxDecoration(
        color: selected ? context.lume.controlHover : null,
        borderRadius: radius,
      ),
      // Content sits on the row's middle line, like the edge bar.
      child: Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [
          if (selected)
            Positioned(
              left: 0,
              top: (LumeSidebar.item - LumeSidebar.edgeBarHeight) / 2,
              child: Container(
                key: const Key('sidebar-edge-bar'),
                width: LumeSidebar.edgeBarWidth,
                height: LumeSidebar.edgeBarHeight,
                decoration: BoxDecoration(
                  color: context.lume.accent,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            ),
          if (collapsed)
            Center(child: mark)
          else
            Padding(
              // Phosphor draws a glyph 1/16 in from its box: start the box
              // that much earlier, so the icon's left edge meets the group
              // headings' text. A playlist's square starts on that edge.
              padding: EdgeInsets.only(left: markStart, right: LumeSpacing.sm),
              child: Row(
                children: [
                  // Every label starts on one column, whatever its mark.
                  SizedBox(
                    width: _textStart - markStart,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: mark,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (selected ? LumeType.bodyStrong : LumeType.body)
                          .copyWith(
                            color: quiet && !selected
                                ? context.lume.textSecondary
                                : context.lume.textPrimary,
                          ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
    final item = Semantics(
      selected: selected,
      button: true,
      label: collapsed ? label : null,
      child: FocusRing(
        borderRadius: radius,
        child: InkWell(onTap: onTap, borderRadius: radius, child: row),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: LumeSpacing.sm,
        vertical: 1,
      ),
      // Beside the icon, not under it where it would cover the next one
      // (UX-09).
      child: collapsed
          ? Tooltip(
              message: label,
              positionDelegate: tooltipBeside,
              child: item,
            )
          : item,
    );
  }
}

/// Places a tooltip to the right of its target, centred on it: for the
/// collapsed sidebar's icons (UX-09).
Offset tooltipBeside(TooltipPositionContext at) => Offset(
  at.target.dx + at.targetSize.width / 2 + LumeSpacing.sm,
  at.target.dy - at.tooltipSize.height / 2,
);

/// Ctrl+B (⌘B on macOS) toggles the sidebar.
class SidebarShortcut extends ConsumerWidget {
  const SidebarShortcut({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mac = defaultTargetPlatform == TargetPlatform.macOS;
    return CallbackShortcuts(
      bindings: {
        SingleActivator(
          LogicalKeyboardKey.keyB,
          control: !mac,
          meta: mac,
        ): () =>
            toggleSidebar(ref, MediaQuery.sizeOf(context).width),
      },
      child: child,
    );
  }
}
