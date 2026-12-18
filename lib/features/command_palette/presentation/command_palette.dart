import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/shell/sidebar.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/command_palette/application/palette_search.dart';
import 'package:lume/features/equalizer/presentation/equalizer_dialog.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/presentation/recent_videos.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/now_playing/application/right_panel.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/settings/presentation/settings_index.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/features/video_player/application/sleep_timer.dart';
import 'package:lume/features/videos/presentation/watch_home.dart'
    show historyPath;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

bool get _isMac => defaultTargetPlatform == TargetPlatform.macOS;

/// Ctrl, or ⌘ on macOS, as shown in the palette and on its button.
String get paletteModifier => _isMac ? '⌘' : 'Ctrl';

/// Ctrl+K (⌘K): the command palette (docs/08).
SingleActivator get paletteActivator =>
    SingleActivator(LogicalKeyboardKey.keyK, control: !_isMac, meta: _isMac);

/// Ctrl+F (⌘F) opens the palette too; it used to search Music.
SingleActivator get findActivator =>
    SingleActivator(LogicalKeyboardKey.keyF, control: !_isMac, meta: _isMac);

/// The kinds of result, in the order their groups show.
enum PaletteKind {
  recentSearch,
  page,
  action,
  setting,
  video,
  folder,
  song,
  album,
  artist,
  playlist,
}

/// One row of the palette.
class PaletteItem {
  const PaletteItem({
    required this.kind,
    required this.title,
    required this.icon,
    required this.run,
    this.subtitle,
    this.shortcut,
    this.keywords,
    this.keepOpen = false,
  });

  final PaletteKind kind;
  final String title;
  final String? subtitle;
  final IconData icon;

  /// Shown on the right, like "Ctrl 3".
  final String? shortcut;

  /// More words a search matches besides [title], not shown (UX-13).
  final String? keywords;

  /// What a search looks in.
  String get searchText => [title, ?subtitle, ?keywords].join(' ');

  /// Runs with the app's context once the palette has closed.
  final void Function(BuildContext context, WidgetRef ref) run;

  /// A recent search fills the box instead of closing the palette.
  final bool keepOpen;
}

/// Opens the command palette over the app (D-06).
Future<void> showCommandPalette(BuildContext context) => showDialog<void>(
  context: context,
  barrierColor: Colors.black.withValues(alpha: 0.32),
  builder: (_) => CommandPalette(appContext: context),
);

/// Goes to Music and shows [tab] (0 Songs, 1 Albums, 2 Artists,
/// 3 Playlists).
void openMusicSection(BuildContext context, WidgetRef ref, int tab) {
  ref.read(musicTabProvider.notifier).select(tab);
  context.go('/music');
}

/// Pages, in the order the palette lists them, with their shortcuts.
List<PaletteItem> palettePages(AppLocalizations l10n) {
  final mod = paletteModifier;
  return [
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.navHome,
      icon: LumeIcons.house,
      shortcut: '$mod 1',
      run: (context, ref) => context.go('/home'),
    ),
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.historyTitle,
      icon: LumeIcons.history,
      run: (context, ref) => context.go(historyPath),
    ),
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.navMovies,
      icon: LumeIcons.filmSlate,
      run: (context, ref) => context.go('/videos/movies'),
    ),
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.navShows,
      icon: LumeIcons.television,
      run: (context, ref) => context.go('/videos/shows'),
    ),
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.navOtherVideos,
      icon: LumeIcons.videoCamera,
      run: (context, ref) => context.go('/videos/other'),
    ),
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.musicTabSongs,
      icon: LumeIcons.music2,
      shortcut: '$mod 2',
      run: (context, ref) => openMusicSection(context, ref, 0),
    ),
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.musicTabAlbums,
      icon: LumeIcons.disc3,
      shortcut: '$mod 3',
      run: (context, ref) => openMusicSection(context, ref, 1),
    ),
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.musicTabArtists,
      icon: LumeIcons.micVocal,
      shortcut: '$mod 4',
      run: (context, ref) => openMusicSection(context, ref, 2),
    ),
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.musicTabPlaylists,
      icon: LumeIcons.listMusic,
      run: (context, ref) => openMusicSection(context, ref, 3),
    ),
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.queueTitle,
      icon: LumeIcons.listOrdered,
      shortcut: '$mod ⇧ Q',
      run: openQueue,
    ),
    PaletteItem(
      kind: PaletteKind.page,
      title: l10n.navSettings,
      icon: LumeIcons.settings,
      shortcut: '$mod ,',
      run: (context, ref) => context.go('/settings'),
    ),
  ];
}

List<PaletteItem> _actions(AppLocalizations l10n) => [
  PaletteItem(
    kind: PaletteKind.action,
    title: l10n.paletteOpenFile,
    icon: LumeIcons.folderOpen,
    shortcut: '$paletteModifier O',
    run: (context, ref) => unawaited(pickAndOpenFiles(context, ref)),
  ),
  PaletteItem(
    kind: PaletteKind.action,
    title: l10n.paletteAddMusicFolder,
    icon: LumeIcons.folderPlus,
    run: (context, ref) => unawaited(addFolder(context, ref)),
  ),
  PaletteItem(
    kind: PaletteKind.action,
    title: l10n.paletteToggleSidebar,
    icon: LumeIcons.panelLeft,
    shortcut: '$paletteModifier B',
    run: (context, ref) => toggleSidebar(ref, MediaQuery.sizeOf(context).width),
  ),
  for (final (mode, title, icon) in [
    ('dark', l10n.paletteThemeDark, LumeIcons.moon),
    ('light', l10n.paletteThemeLight, LumeIcons.sun),
    ('system', l10n.paletteThemeSystem, LumeIcons.monitor),
  ])
    PaletteItem(
      kind: PaletteKind.action,
      title: title,
      icon: icon,
      run: (context, ref) => unawaited(
        ref.read(appSettingsControllerProvider.notifier).setThemeMode(mode),
      ),
    ),
];

/// Shuffle, repeat, sleep timer and equalizer (UX-13). Only searched,
/// not listed while the box is empty. Shuffle and repeat offer the change
/// from where they are now.
List<PaletteItem> paletteListening(
  AppLocalizations l10n, {
  required bool shuffle,
  required QueueRepeat repeat,
  required bool sleeping,
}) => [
  PaletteItem(
    kind: PaletteKind.action,
    title: shuffle ? l10n.paletteShuffleOff : l10n.paletteShuffleOn,
    icon: LumeIcons.shuffle,
    run: (context, ref) =>
        unawaited(ref.read(musicPlaybackProvider.notifier).toggleShuffle()),
  ),
  for (final (mode, title, icon) in [
    (QueueRepeat.all, l10n.paletteRepeatAll, LumeIcons.repeat),
    (QueueRepeat.one, l10n.paletteRepeatOne, LumeIcons.repeat1),
    (QueueRepeat.off, l10n.paletteRepeatOff, LumeIcons.repeat),
  ])
    if (mode != repeat)
      PaletteItem(
        kind: PaletteKind.action,
        title: title,
        icon: icon,
        run: (context, ref) =>
            unawaited(ref.read(musicPlaybackProvider.notifier).setRepeat(mode)),
      ),
  if (sleeping)
    PaletteItem(
      kind: PaletteKind.action,
      title: l10n.paletteSleepOff,
      icon: LumeIcons.moon,
      run: (context, ref) =>
          unawaited(ref.read(sleepTimerProvider.notifier).cancel()),
    ),
  for (final minutes in sleepTimerMinutes)
    PaletteItem(
      kind: PaletteKind.action,
      title: l10n.paletteSleepIn(minutes),
      icon: LumeIcons.moon,
      run: (context, ref) =>
          unawaited(ref.read(sleepTimerProvider.notifier).start(minutes)),
    ),
  PaletteItem(
    kind: PaletteKind.action,
    title: l10n.paletteSleepEndOfFile,
    icon: LumeIcons.moon,
    run: (context, ref) =>
        unawaited(ref.read(sleepTimerProvider.notifier).startEndOfFile()),
  ),
  PaletteItem(
    kind: PaletteKind.action,
    title: l10n.settingsOpenEqualizer,
    icon: LumeIcons.slidersHorizontal,
    run: (context, ref) => unawaited(showEqualizerDialog(context)),
  ),
];

/// Settings pages, then every setting on them by name (UX-13).
List<PaletteItem> paletteSettings(AppLocalizations l10n) => [
  for (final page in SettingsPage.values)
    PaletteItem(
      kind: PaletteKind.setting,
      title: page.label(l10n),
      subtitle: l10n.navSettings,
      icon: page.icon,
      run: (context, ref) => context.go(page.path),
    ),
  for (final entry in settingsIndex(l10n))
    PaletteItem(
      kind: PaletteKind.setting,
      title: entry.label,
      subtitle: l10n.paletteSettingWhere(entry.page.label(l10n)),
      keywords: entry.hint,
      icon: entry.page.icon,
      run: (context, ref) => context.go(entry.page.path),
    ),
];

/// The palette itself: a search box over grouped results. Up and Down
/// (or Tab) move, Enter chooses, Esc closes.
class CommandPalette extends ConsumerStatefulWidget {
  const CommandPalette({required this.appContext, super.key});

  /// Where results run: the page under the palette.
  final BuildContext appContext;

  @override
  ConsumerState<CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends ConsumerState<CommandPalette> {
  final _box = TextEditingController();
  final _scroll = ScrollController();
  final _selectedKey = GlobalKey();
  Timer? _debounce;
  String _query = '';
  int _selected = 0;

  /// Set once a result runs: Enter can arrive as a key and as the text
  /// box's submit, and only one may act.
  bool _chosen = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _box.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _typed(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 120), () {
      if (!mounted) return;
      setState(() {
        _query = text.trim();
        _selected = 0;
      });
    });
  }

  List<PaletteItem> _items(AppLocalizations l10n) {
    final query = _query;
    if (query.isEmpty) {
      final recent = ref.watch(recentSearchesProvider).value ?? const [];
      return [
        for (final search in recent)
          PaletteItem(
            kind: PaletteKind.recentSearch,
            title: search,
            icon: LumeIcons.history,
            keepOpen: true,
            run: (_, _) {},
          ),
        ...palettePages(l10n),
        ..._actions(l10n),
      ];
    }
    List<PaletteItem> fixed(List<PaletteItem> all) {
      final found = [
        for (final item in all)
          if (paletteMatches(query, item.searchText)) item,
      ];
      return found..sort(
        (a, b) => paletteRank(query, a.title) - paletteRank(query, b.title),
      );
    }

    final data =
        ref.watch(paletteDataProvider(query)).value ?? PaletteData.empty;
    final music = ref.watch(musicPlaybackProvider);
    return [
      ...fixed(palettePages(l10n)),
      ...fixed([
        ..._actions(l10n),
        ...paletteListening(
          l10n,
          shuffle: music.shuffle,
          repeat: music.repeat,
          sleeping: ref.watch(sleepTimerProvider).active,
        ),
      ]).take(paletteGroupLimit * 2),
      ...fixed(paletteSettings(l10n)).take(paletteGroupLimit),
      for (final video in data.videos)
        PaletteItem(
          kind: PaletteKind.video,
          title: video.displayTitle,
          subtitle: recentCaption(l10n, video),
          icon: LumeIcons.film,
          run: (context, ref) =>
              unawaited(openDroppedFiles(context, ref, [video.path])),
        ),
      for (final folder in data.folders)
        PaletteItem(
          kind: PaletteKind.folder,
          title: folder.name,
          subtitle: folder.path,
          icon: LumeIcons.folder,
          run: (context, ref) => unawaited(
            ref
                .read(recentControllerProvider.notifier)
                .showInFolder(folder.firstVideo),
          ),
        ),
      for (final (index, track) in data.library.songs.indexed)
        PaletteItem(
          kind: PaletteKind.song,
          title: track.title,
          subtitle: '${track.artist} · ${track.album}',
          icon: LumeIcons.music2,
          run: (context, ref) => unawaited(
            ref
                .read(musicPlaybackProvider.notifier)
                .play(data.library.songs, index: index),
          ),
        ),
      for (final album in data.library.albums)
        PaletteItem(
          kind: PaletteKind.album,
          title: album.title,
          subtitle: album.albumArtist,
          icon: LumeIcons.disc3,
          run: (context, ref) =>
              unawaited(context.push('/music/album/${album.id}')),
        ),
      for (final artist in data.library.artists)
        PaletteItem(
          kind: PaletteKind.artist,
          title: artist.name,
          subtitle: l10n.musicSongCount(artist.trackCount),
          icon: LumeIcons.micVocal,
          run: (context, ref) =>
              unawaited(context.push('/music/artist/${artist.id}')),
        ),
      for (final playlist in data.playlists)
        PaletteItem(
          kind: PaletteKind.playlist,
          title: playlist.name,
          subtitle: l10n.musicSongCount(playlist.trackCount),
          icon: LumeIcons.listMusic,
          run: (context, ref) =>
              unawaited(context.push('/music/playlist/${playlist.id}')),
        ),
    ];
  }

  void _move(int by, int count) {
    if (count == 0) return;
    setState(() => _selected = (_selected + by) % count);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _selectedKey.currentContext;
      if (row != null) {
        unawaited(
          Scrollable.ensureVisible(
            row,
            alignmentPolicy: by > 0
                ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
                : ScrollPositionAlignmentPolicy.keepVisibleAtStart,
          ),
        );
      }
    });
  }

  void _choose(PaletteItem item) {
    if (item.keepOpen) {
      _debounce?.cancel();
      _box
        ..text = item.title
        ..selection = TextSelection.collapsed(offset: item.title.length);
      setState(() {
        _query = item.title;
        _selected = 0;
      });
      return;
    }
    if (_chosen) return;
    _chosen = true;
    if (_query.isNotEmpty) {
      unawaited(ref.read(recentSearchesProvider.notifier).add(_query));
    }
    Navigator.of(context).pop();
    final appContext = widget.appContext;
    if (appContext.mounted) item.run(appContext, ref);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.lume;
    final items = _items(l10n);
    if (_selected >= items.length) _selected = 0;
    final rows = <Widget>[];
    PaletteKind? group;
    for (final (index, item) in items.indexed) {
      if (item.kind != group) {
        group = item.kind;
        rows.add(_GroupTitle(_groupName(l10n, item.kind)));
      }
      rows.add(
        _Row(
          key: index == _selected ? _selectedKey : null,
          item: item,
          selected: index == _selected,
          onTap: () => _choose(item),
          onHover: () => setState(() => _selected = index),
        ),
      );
    }
    final searching = _query.isNotEmpty;
    final loading =
        searching && ref.watch(paletteDataProvider(_query)).isLoading;

    return Dialog(
      alignment: Alignment.topCenter,
      insetPadding: const EdgeInsets.only(
        top: LumeCommandPalette.topInset,
        left: LumeSpacing.xl,
        right: LumeSpacing.xl,
        bottom: LumeSpacing.xl,
      ),
      backgroundColor: palette.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(LumeRadius.lg),
        side: BorderSide(color: palette.panelBorder),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: LumeCommandPalette.width,
          maxHeight: LumeCommandPalette.maxHeight,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                    _move(1, items.length),
                const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                    _move(-1, items.length),
                const SingleActivator(LogicalKeyboardKey.tab): () =>
                    _move(1, items.length),
                const SingleActivator(
                  LogicalKeyboardKey.tab,
                  shift: true,
                ): () =>
                    _move(-1, items.length),
                const SingleActivator(LogicalKeyboardKey.enter): () {
                  if (items.isNotEmpty) _choose(items[_selected]);
                },
                const SingleActivator(LogicalKeyboardKey.numpadEnter): () {
                  if (items.isNotEmpty) _choose(items[_selected]);
                },
              },
              child: TextField(
                key: const Key('palette-box'),
                controller: _box,
                autofocus: true,
                onChanged: _typed,
                onSubmitted: (_) {
                  if (items.isNotEmpty) _choose(items[_selected]);
                },
                style: LumeType.title.copyWith(
                  fontWeight: FontWeight.w500,
                  color: palette.textPrimary,
                ),
                cursorColor: palette.accent,
                decoration: InputDecoration(
                  hintText: l10n.paletteHint,
                  hintStyle: LumeType.title.copyWith(
                    fontWeight: FontWeight.w500,
                    color: palette.textSecondary,
                  ),
                  prefixIcon: Icon(
                    LumeIcons.search,
                    size: 18,
                    color: palette.textSecondary,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: LumeSpacing.lg,
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: palette.divider),
            if (searching && items.isEmpty && !loading)
              Padding(
                padding: const EdgeInsets.all(LumeSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.musicNoResults(_query),
                      style: LumeType.bodyStrong.copyWith(
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: LumeSpacing.xs),
                    Text(
                      l10n.musicNoResultsBody,
                      style: LumeType.body.copyWith(
                        color: palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              )
            else
              Flexible(
                child: ListView(
                  controller: _scroll,
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: LumeSpacing.sm,
                    vertical: LumeSpacing.sm,
                  ),
                  children: rows,
                ),
              ),
            Divider(height: 1, color: palette.divider),
            _Footer(l10n: l10n),
          ],
        ),
      ),
    );
  }
}

String _groupName(AppLocalizations l10n, PaletteKind kind) => switch (kind) {
  PaletteKind.recentSearch => l10n.paletteRecentSearches,
  PaletteKind.page => l10n.palettePages,
  PaletteKind.action => l10n.paletteActions,
  PaletteKind.setting => l10n.navSettings,
  PaletteKind.video => l10n.paletteVideos,
  PaletteKind.folder => l10n.paletteFolders,
  PaletteKind.song => l10n.musicSongsHeading,
  PaletteKind.album => l10n.musicAlbumsHeading,
  PaletteKind.artist => l10n.musicArtistsHeading,
  PaletteKind.playlist => l10n.musicTabPlaylists,
};

class _GroupTitle extends StatelessWidget {
  const _GroupTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      LumeSpacing.md,
      LumeSpacing.md,
      LumeSpacing.md,
      LumeSpacing.xs,
    ),
    child: Semantics(
      header: true,
      child: Text(
        text.toUpperCase(),
        style: LumeType.caption.copyWith(color: context.lume.textTertiary),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.onHover,
    super.key,
  });

  final PaletteItem item;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onHover;

  @override
  Widget build(BuildContext context) {
    final palette = context.lume;
    return Semantics(
      button: true,
      selected: selected,
      child: MouseRegion(
        onHover: (_) {
          if (!selected) onHover();
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: LumeCommandPalette.row,
            padding: const EdgeInsets.symmetric(horizontal: LumeSpacing.md),
            decoration: BoxDecoration(
              color: selected ? palette.controlHover : null,
              borderRadius: BorderRadius.circular(LumeRadius.sm),
            ),
            child: Row(
              children: [
                Icon(item.icon, size: 16, color: palette.textSecondary),
                const SizedBox(width: LumeSpacing.md),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: LumeType.body.copyWith(
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                      if (item.subtitle case final subtitle?) ...[
                        const SizedBox(width: LumeSpacing.sm),
                        Flexible(
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LumeType.caption.copyWith(
                              color: palette.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: LumeSpacing.md),
                if (item.shortcut case final shortcut?)
                  _Keys(shortcut)
                else if (selected)
                  Icon(
                    LumeIcons.cornerDownLeft,
                    size: 14,
                    color: palette.textTertiary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A shortcut drawn as small key caps.
class _Keys extends StatelessWidget {
  const _Keys(this.keys);

  final String keys;

  @override
  Widget build(BuildContext context) {
    final palette = context.lume;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final key in keys.split(' '))
          Container(
            margin: const EdgeInsets.only(left: LumeSpacing.xs),
            padding: const EdgeInsets.symmetric(
              horizontal: LumeSpacing.xs + 2,
              vertical: 1,
            ),
            decoration: BoxDecoration(
              color: palette.tile,
              borderRadius: BorderRadius.circular(LumeRadius.sm),
              border: Border.all(color: palette.divider),
            ),
            child: Text(
              key,
              style: LumeType.caption.copyWith(color: palette.textSecondary),
            ),
          ),
      ],
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.l10n});

  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final style = LumeType.caption.copyWith(color: context.lume.textSecondary);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: LumeSpacing.lg,
        vertical: LumeSpacing.sm,
      ),
      child: Row(
        children: [
          const _Keys('↑ ↓'),
          const SizedBox(width: LumeSpacing.xs),
          Text(l10n.paletteMove, style: style),
          const SizedBox(width: LumeSpacing.lg),
          const _Keys('↵'),
          const SizedBox(width: LumeSpacing.xs),
          Text(l10n.paletteChoose, style: style),
          const SizedBox(width: LumeSpacing.lg),
          const _Keys('Esc'),
          const SizedBox(width: LumeSpacing.xs),
          Text(l10n.paletteClose, style: style),
        ],
      ),
    );
  }
}
