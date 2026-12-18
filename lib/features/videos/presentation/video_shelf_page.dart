import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/empty_state.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart'
    show SettingsPage;
import 'package:lume/features/videos/application/library_videos.dart';
import 'package:lume/features/videos/presentation/library_grid.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/video_library.dart';
import 'package:material_ui/material_ui.dart';

/// A shelf of the video library shown as one grid (V-07).
enum VideoShelf {
  /// Videos whose names carry a year.
  movies('movie'),

  /// Videos that are neither films nor episodes.
  other('other');

  const VideoShelf(this.kind);

  /// The `video_items.kind` it shows.
  final String kind;

  /// Its address.
  String get path => '/videos/$name';
}

/// Movies or Other videos (V-07): a summary line, filters and a sort
/// over an even grid of cards.
class VideoShelfPage extends ConsumerStatefulWidget {
  /// Creates the page for [shelf].
  const VideoShelfPage({required this.shelf, super.key});

  /// The shelf shown.
  final VideoShelf shelf;

  @override
  ConsumerState<VideoShelfPage> createState() => _VideoShelfPageState();
}

class _VideoShelfPageState extends ConsumerState<VideoShelfPage> {
  LibraryFilter _filter = LibraryFilter.all;
  LibrarySort _sort = LibrarySort.recentlyWatched;

  String get _storageId => 'shelf-${widget.shelf.name}';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Back and Forward come back to the same filter and order (D-05).
    final saved = PageStorage.maybeOf(context)
        ?.readState(context, identifier: _storageId);
    if (saved case (final LibraryFilter f, final LibrarySort s)) {
      _filter = f;
      _sort = s;
    }
  }

  void _save() =>
      PageStorage.maybeOf(context)
          ?.writeState(context, (_filter, _sort), identifier: _storageId);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shelf = widget.shelf;
    final title = switch (shelf) {
      VideoShelf.movies => l10n.navMovies,
      VideoShelf.other => l10n.navOtherVideos,
    };
    final folders = ref.watch(videoFolderListProvider).value;
    final scanning = ref.watch(videoScanningProvider).value ?? false;
    final all = <LibraryVideo>[
      for (final v
          in ref.watch(libraryVideosProvider).value ?? const <LibraryVideo>[])
        if (v.item.kind == shelf.kind) v,
    ];
    final shown = sortLibrary(filterLibrary(all, _filter), _sort);

    Widget body;
    if (folders != null && folders.isEmpty) {
      body = EmptyState(
        key: const Key('library-no-folders'),
        title: l10n.libraryNoFolders,
        body: l10n.libraryNoFoldersBody,
        actions: [
          FilledButton(
            key: const Key('library-add-folder'),
            onPressed: () => context.go(SettingsPage.library.path),
            child: Text(l10n.libraryAddFolder),
          ),
        ],
      );
    } else if (all.isEmpty) {
      body = EmptyState(
        key: const Key('library-empty'),
        title: scanning
            ? l10n.settingsVideoScanning
            : switch (shelf) {
                VideoShelf.movies => l10n.libraryNoMovies,
                VideoShelf.other => l10n.libraryNoOther,
              },
        body: scanning
            ? null
            : switch (shelf) {
                VideoShelf.movies => l10n.libraryNoMoviesBody,
                VideoShelf.other => l10n.libraryNoOtherBody,
              },
      );
    } else {
      body = LayoutBuilder(
        builder: (context, constraints) => ListView(
          key: PageStorageKey(_storageId),
          padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
          children: [
            LibraryControls(
              filter: _filter,
              onFilter: (f) => setState(() {
                _filter = f;
                _save();
              }),
              sort: _sort,
              onSort: (s) => setState(() {
                _sort = s;
                _save();
              }),
            ),
            const SizedBox(height: LumeSpacing.lg),
            if (shown.isEmpty)
              Text(
                l10n.libraryNoMatch,
                style: LumeType.body.copyWith(
                  color: context.lume.textSecondary,
                ),
              )
            else
              LibraryGrid(
                videos: shown,
                width: constraints.maxWidth,
                caption: switch (shelf) {
                  VideoShelf.movies => null,
                  VideoShelf.other => (v) => _otherCaption(l10n, v),
                },
              ),
          ],
        ),
      );
    }

    return PageFrame(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(title: title),
          if (all.isNotEmpty)
            Text(
              _summary(l10n, all),
              key: const Key('library-summary'),
              style: LumeType.body.copyWith(color: context.lume.textSecondary),
            ),
          const SizedBox(height: LumeLayout.headerGap),
          Expanded(child: body),
        ],
      ),
    );
  }

  /// "12 films in ~/Videos/Movies · 4 in progress".
  String _summary(AppLocalizations l10n, List<LibraryVideo> all) {
    final count = switch (widget.shelf) {
      VideoShelf.movies => l10n.libraryFilmCount(all.length),
      VideoShelf.other => l10n.libraryVideoCount(all.length),
    };
    final folder = libraryFolder(all);
    final started = all.where((v) => v.state == WatchState.inProgress).length;
    return [
      if (folder == null) count else l10n.libraryInFolder(count, folder),
      if (started > 0) l10n.libraryInProgressCount(started),
    ].join(' · ');
  }

  /// Other videos have no year: their length, and the folder they sit in.
  String _otherCaption(AppLocalizations l10n, LibraryVideo v) => [
    parentName(v),
    if (libraryCaption(l10n, v) case final c when c.isNotEmpty) c,
  ].join(' · ');
}
