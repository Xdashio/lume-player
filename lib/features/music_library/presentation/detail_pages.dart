import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/shell/nav_history.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/art_colour.dart';
import 'package:lume/core/widgets/lume_menu.dart';
import 'package:lume/core/widgets/tag_style.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/db/daos/library_dao.dart';
import 'package:lume/data/db/daos/playlist_dao.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/library_cards.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/music_library/presentation/song_actions.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/features/playlists/application/playlists.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// An album's page (docs/07 — Music, D-10). On a wide window it splits:
/// the art and everything about the album held still on the left, the
/// songs scrolling on the right, grouped by disc. Narrower, the art sits
/// above the songs.
class AlbumPage extends ConsumerWidget {
  const AlbumPage({required this.albumId, super.key});

  final int albumId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final album = ref.watch(albumSummaryProvider(albumId));
    final tracksValue = ref.watch(albumTracksProvider(albumId));
    // Wait for both, so a restored scroll offset lands on the full page.
    if (!album.hasValue || !tracksValue.hasValue) return const Scaffold();
    final tracks = tracksValue.requireValue;
    final summary = album.requireValue;
    if (summary == null) {
      return _Gone(message: l10n.musicAlbumGone);
    }
    final facts = [
      if (summary.year != null) '${summary.year}',
      l10n.musicSongCount(summary.trackCount),
      trackLength(summary.durationMs),
    ].join(' · ');
    final format = albumFormat(tracks, l10n);
    final songs = _albumSongs(
      ref,
      tracks,
      l10n,
      'album-$albumId',
      summary.albumArtist,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            constraints.maxWidth - LumeLayout.subPagePadding.horizontal;
        if (width < LumeDetail.splitFrom) {
          return _Page(
            storageKey: 'album-$albumId',
            artHash: summary.artHash,
            children: [
              _DetailHeader(
                art: _albumArt(summary, LumeSizes.detailArt),
                kind: l10n.musicSortAlbum,
                title: summary.title,
                subtitle: summary.albumArtist,
                facts: facts,
                format: format,
                tracks: tracks,
                albumMenu: true,
              ),
              const SizedBox(height: LumeSpacing.xxl),
              ...songs,
            ],
          );
        }
        return Scaffold(
          body: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ArtBand(artHash: summary.artHash),
              ),
              Padding(
                padding: LumeLayout.subPagePadding.copyWith(
                  top: LumeDetail.headerTop,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      key: const Key('album-art-column'),
                      width: LumeDetail.artColumn,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: LumeSpacing.xxl),
                        child: _AlbumColumn(
                          summary: summary,
                          facts: facts,
                          format: format,
                          tracks: tracks,
                        ),
                      ),
                    ),
                    const SizedBox(width: LumeDetail.columnGap),
                    Expanded(
                      child: PageStorage(
                        bucket: navPageStorage,
                        child: ListView(
                          key: PageStorageKey('album-$albumId'),
                          padding: const EdgeInsets.only(
                            bottom: LumeSpacing.xxl,
                          ),
                          children: songs,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

Widget _albumArt(AlbumSummary summary, double size) => AlbumArt(
  artHash: summary.artHash,
  seed: albumArtSeed(summary.title, summary.albumArtist),
  size: size,
  radius: LumeRadius.md,
);

/// The file format an album's songs share, quietly, like "FLAC · 96 kHz"
/// or "MP3 · 320 kbps". Null when they differ or the files don't say.
String? albumFormat(List<Track> tracks, AppLocalizations l10n) {
  if (tracks.isEmpty) return null;
  final codecs = {for (final t in tracks) t.codec?.toUpperCase()};
  final codec = codecs.length == 1 ? codecs.single : null;
  if (codec == null || codec.isEmpty) return null;
  const lossless = {'FLAC', 'WAV', 'AIFF', 'AIF', 'APE', 'WV', 'ALAC'};
  if (lossless.contains(codec)) {
    final rates = {for (final t in tracks) t.sampleRate};
    final rate = rates.length == 1 ? rates.single : null;
    if (rate == null || rate <= 0) return codec;
    final khz = (rate / 1000)
        .toStringAsFixed(1)
        .replaceFirst(RegExp(r'\.0$'), '');
    return '$codec · ${l10n.musicKhz(khz)}';
  }
  final rates = {for (final t in tracks) t.bitrate};
  final rate = rates.length == 1 ? rates.single : null;
  if (rate == null || rate <= 0) return codec;
  // Tags give bits per second; a few readers give kilobits.
  final kbps = rate >= 2000 ? (rate / 1000).round() : rate;
  return '$codec · ${l10n.musicKbps(kbps)}';
}

/// An album's songs in order, with a heading over each disc when there
/// is more than one.
List<Widget> _albumSongs(
  WidgetRef ref,
  List<Track> tracks,
  AppLocalizations l10n,
  String listKey,
  String albumArtist,
) {
  final discs = {
    for (final t in tracks)
      if (t.discNo != null) t.discNo,
  };
  final grouped = discs.length > 1;
  int? disc;
  return [
    for (final (index, track) in tracks.indexed) ...[
      if (grouped && track.discNo != null && track.discNo != disc) ...[
        _DiscHeading(
          number: disc = track.discNo!,
          first: index == 0,
          label: l10n.musicDisc(track.discNo!),
        ),
      ],
      TrackRow(
        key: ValueKey(track.id),
        track: track,
        number: track.trackNo,
        showAlbum: false,
        sameArtist: albumArtist,
        inList: (key: listKey, tracks: tracks, index: index),
        onPlay: () => _play(ref, tracks, index),
      ),
    ],
  ];
}

class _DiscHeading extends StatelessWidget {
  const _DiscHeading({
    required this.number,
    required this.first,
    required this.label,
  });

  final int number;
  final bool first;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: Key('disc-$number'),
      padding: EdgeInsets.fromLTRB(
        LumeSpacing.sm,
        first ? 0 : LumeSpacing.xl,
        LumeSpacing.sm,
        LumeSpacing.sm,
      ),
      child: Text(
        label,
        style: LumeType.bodyStrong.copyWith(color: context.lume.textSecondary),
      ),
    );
  }
}

/// The album page's left column on a wide window: the cover, what the
/// album is, Play and Shuffle.
class _AlbumColumn extends StatelessWidget {
  const _AlbumColumn({
    required this.summary,
    required this.facts,
    required this.format,
    required this.tracks,
  });

  final AlbumSummary summary;
  final String facts;
  final String? format;
  final List<Track> tracks;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final format = this.format;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _albumArt(summary, LumeDetail.artColumn),
        const SizedBox(height: LumeSpacing.xl),
        Text(
          l10n.musicSortAlbum,
          style: LumeType.caption.copyWith(color: context.lume.textTertiary),
        ),
        const SizedBox(height: LumeSpacing.xs),
        Text(
          summary.title,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: LumeType.titleL.copyWith(
            color: tagColor(summary.title, context.lume.textPrimary),
            fontSize: 28,
            height: 1.2,
          ),
        ),
        const SizedBox(height: LumeSpacing.xs),
        Text(
          summary.albumArtist,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: LumeType.title.copyWith(
            color: tagColor(summary.albumArtist, context.lume.textSecondary),
          ),
        ),
        const SizedBox(height: LumeSpacing.sm),
        Text(
          facts,
          style: LumeType.caption.copyWith(color: context.lume.textSecondary),
        ),
        if (format != null)
          Text(
            format,
            key: const Key('album-format'),
            style: LumeType.caption.copyWith(color: context.lume.textTertiary),
          ),
        const SizedBox(height: LumeSpacing.lg),
        _PlayButtons(tracks: tracks, albumMenu: true),
      ],
    );
  }
}

/// An artist's page (D-10): art, name, album and song counts, Play and
/// Shuffle; their albums as a shelf by year; then their most played
/// songs and all their songs, in two columns on a wide window.
class ArtistPage extends ConsumerWidget {
  const ArtistPage({required this.artistId, super.key});

  final int artistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final artist = ref.watch(artistSummaryProvider(artistId));
    final albumsValue = ref.watch(artistAlbumsProvider(artistId));
    final tracksValue = ref.watch(artistTracksProvider(artistId));
    // Wait for all three, so a restored scroll offset lands on the full page.
    if (!artist.hasValue || !albumsValue.hasValue || !tracksValue.hasValue) {
      return const Scaffold();
    }
    final albums = albumsValue.requireValue;
    final tracks = tracksValue.requireValue;
    final summary = artist.requireValue;
    if (summary == null) return _Gone(message: l10n.musicArtistGone);
    final mostPlayed = mostPlayedTracks(tracks);
    // A shorter hero on a short window, so the shelf shows (UX-08).
    final art =
        MediaQuery.sizeOf(context).height < LumeDetail.compactBelowHeight
        ? LumeDetail.compactArt
        : LumeSizes.detailArt;
    return LayoutBuilder(
      builder: (context, constraints) {
        final twoColumns =
            constraints.maxWidth - LumeLayout.subPagePadding.horizontal >=
            LumeDetail.twoColumnsFrom;
        List<Widget> rows(
          List<Track> list,
          String listKey, {
          bool columns = true,
        }) => [
          for (final (index, track) in list.indexed)
            TrackRow(
              key: ValueKey(track.id),
              track: track,
              number: index + 1,
              showAlbum: !(twoColumns && columns),
              albumUnderTitle: twoColumns && columns,
              sameArtist: summary.name,
              inList: (key: listKey, tracks: list, index: index),
              onPlay: () => _play(ref, list, index),
            ),
        ];
        return _Page(
          storageKey: 'artist-$artistId',
          artHash: summary.artHash,
          children: [
            _DetailHeader(
              art: AlbumArt(
                artHash: summary.artHash,
                artHashes: summary.artHashes,
                seed: summary.name,
                kind: ArtKind.artist,
                size: art,
                radius: art / 2,
              ),
              kind: l10n.musicSortArtist,
              title: summary.name,
              facts: [
                l10n.musicAlbumCount(albums.length),
                l10n.musicSongCount(summary.trackCount),
              ].join(' · '),
              tracks: tracks,
            ),
            if (albums.isNotEmpty) ...[
              const SizedBox(height: LumeDetail.sectionGap),
              SectionTitle(l10n.musicAlbumsHeading),
              _AlbumShelf(artistId: artistId, albums: albums),
            ],
            if (mostPlayed.isNotEmpty) ...[
              const SizedBox(height: LumeDetail.sectionGap),
              SectionTitle(l10n.musicMostPlayed),
              // One column, a short ranked list (UX-08).
              _SongColumns(
                key: const Key('artist-most-played'),
                twoColumns: false,
                children: rows(
                  mostPlayed,
                  'artist-$artistId-top',
                  columns: false,
                ),
              ),
            ],
            const SizedBox(height: LumeDetail.sectionGap),
            SectionTitle(
              mostPlayed.isEmpty ? l10n.musicSongsHeading : l10n.musicAllSongs,
            ),
            _SongColumns(
              key: const Key('artist-songs'),
              twoColumns: twoColumns,
              children: rows(tracks, 'artist-$artistId-all'),
            ),
          ],
        );
      },
    );
  }
}

/// An artist's songs that have been played, most first, at most
/// [LumeDetail.mostPlayed]. Ties keep album order.
List<Track> mostPlayedTracks(List<Track> tracks) {
  final played = [
    for (final t in tracks)
      if (t.playCount > 0) t,
  ];
  // List.sort isn't stable, so ties go back to album order by index.
  final order = {for (final (i, t) in tracks.indexed) t.id: i};
  played.sort((a, b) {
    final byCount = b.playCount.compareTo(a.playCount);
    return byCount != 0 ? byCount : order[a.id]!.compareTo(order[b.id]!);
  });
  return played.take(LumeDetail.mostPlayed).toList();
}

/// An artist's albums in one row that scrolls sideways, oldest first,
/// each with its year.
class _AlbumShelf extends StatefulWidget {
  const _AlbumShelf({required this.artistId, required this.albums});

  final int artistId;
  final List<AlbumSummary> albums;

  @override
  State<_AlbumShelf> createState() => _AlbumShelfState();
}

class _AlbumShelfState extends State<_AlbumShelf> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SizedBox(
      height: LumeDetail.shelfCard + LumeSizes.albumCardText,
      child: Scrollbar(
        controller: _scroll,
        child: ListView.separated(
          key: PageStorageKey('artist-${widget.artistId}-albums'),
          controller: _scroll,
          scrollDirection: Axis.horizontal,
          itemCount: widget.albums.length,
          separatorBuilder: (_, _) => const SizedBox(width: LumeSpacing.lg),
          itemBuilder: (context, index) {
            final album = widget.albums[index];
            return SizedBox(
              width: LumeDetail.shelfCard,
              child: AlbumCard(
                album: album,
                subtitle:
                    album.year?.toString() ??
                    l10n.musicSongCount(album.trackCount),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Song rows in one column, or split down the middle into two.
class _SongColumns extends StatelessWidget {
  const _SongColumns({
    required this.twoColumns,
    required this.children,
    super.key,
  });

  final bool twoColumns;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (!twoColumns || children.length < 2) {
      return Column(children: children);
    }
    final half = (children.length + 1) ~/ 2;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Column(children: children.sublist(0, half))),
        const SizedBox(width: LumeSpacing.xxl),
        Expanded(child: Column(children: children.sublist(half))),
      ],
    );
  }
}

/// A scrolling detail page. The toolbar's trail and Back lead out of it
/// (D-05), and its scroll offset comes back when the user returns.
class _Page extends StatelessWidget {
  const _Page({required this.children, this.storageKey, this.artHash});

  final List<Widget> children;

  /// The cover whose colour bands the top of the page (D-14).
  final String? artHash;

  /// Names this page's saved scroll offset; none for a page that is gone.
  final String? storageKey;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ArtBand(artHash: artHash),
          ),
          PageStorage(
            bucket: navPageStorage,
            child: ListView(
              key: storageKey == null ? null : PageStorageKey(storageKey),
              padding: LumeLayout.subPagePadding.copyWith(
                top: LumeDetail.headerTop,
                bottom: LumeSpacing.xxl,
              ),
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// An album or artist that left the library while its page was open.
class _Gone extends StatelessWidget {
  const _Gone({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return _Page(
      children: [
        const SizedBox(height: LumeSpacing.xxxl),
        MusicEmptyState(title: message),
      ],
    );
  }
}

/// Plays [tracks] from [index] as music.
void _play(WidgetRef ref, List<Track> tracks, int index) => unawaited(
  ref.read(musicPlaybackProvider.notifier).play(tracks, index: index),
);

class _DetailHeader extends ConsumerWidget {
  const _DetailHeader({
    required this.art,
    required this.kind,
    required this.title,
    required this.facts,
    required this.tracks,
    this.subtitle,
    this.format,
    this.albumMenu = false,
  });

  /// Whether Play and Shuffle have the album's "…" menu beside them.
  final bool albumMenu;

  /// The songs Play and Shuffle play.
  final List<Track> tracks;

  final Widget art;
  final String kind;
  final String title;
  final String? subtitle;
  final String facts;
  final String? format;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitle = this.subtitle;
    final format = this.format;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        KeyedSubtree(key: const Key('detail-art'), child: art),
        const SizedBox(width: LumeSpacing.xxl),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                kind,
                style: LumeType.caption.copyWith(
                  color: context.lume.textTertiary,
                ),
              ),
              const SizedBox(height: LumeSpacing.xs),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: LumeType.titleL.copyWith(
                  color: tagColor(title, context.lume.textPrimary),
                  fontSize: 32,
                  height: 1.2,
                ),
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: LumeType.title.copyWith(
                    color: tagColor(subtitle, context.lume.textSecondary),
                  ),
                ),
              const SizedBox(height: LumeSpacing.sm),
              Text(
                facts,
                style: LumeType.caption.copyWith(
                  color: context.lume.textSecondary,
                ),
              ),
              if (format != null)
                Text(
                  format,
                  key: const Key('album-format'),
                  style: LumeType.caption.copyWith(
                    color: context.lume.textTertiary,
                  ),
                ),
              const SizedBox(height: LumeSpacing.lg),
              _PlayButtons(tracks: tracks, albumMenu: albumMenu),
            ],
          ),
        ),
      ],
    );
  }
}

/// Play (the one amber button, D-02) and Shuffle for a page's songs.
class _PlayButtons extends ConsumerWidget {
  const _PlayButtons({required this.tracks, this.albumMenu = false});

  final List<Track> tracks;

  /// Adds the album's "…" menu after Shuffle (UX-08).
  final bool albumMenu;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    // Wraps rather than overflows in the narrow art column.
    return Wrap(
      spacing: LumeSpacing.md,
      runSpacing: LumeSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        FilledButton.icon(
          onPressed: tracks.isEmpty ? null : () => _play(ref, tracks, 0),
          icon: const Icon(LumeIcons.play, size: 18),
          label: Text(l10n.musicPlay),
          style: FilledButton.styleFrom(
            backgroundColor: context.lume.accent,
            foregroundColor: context.lume.onAccent,
          ),
        ),
        OutlinedButton.icon(
          onPressed: tracks.isEmpty
              ? null
              : () => unawaited(
                  ref
                      .read(musicPlaybackProvider.notifier)
                      .play(tracks, shuffle: true),
                ),
          icon: const Icon(LumeIcons.shuffle, size: 18),
          label: Text(l10n.musicShuffle),
        ),
        if (albumMenu && tracks.isNotEmpty) _AlbumMenu(tracks: tracks),
      ],
    );
  }
}

/// "…" after Play and Shuffle on an album page (UX-08): the whole album
/// next or at the end of the queue, into a playlist, or its folder.
class _AlbumMenu extends ConsumerWidget {
  const _AlbumMenu({required this.tracks});

  final List<Track> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final playlists =
        ref.watch(playlistListProvider).value ?? const <PlaylistSummary>[];
    Future<void> showInFolder() async {
      final shown = await ref
          .read(libraryActionsProvider.notifier)
          .showInFolder(tracks.first.path);
      if (!shown && context.mounted) {
        unawaited(showToast(context, l10n.recentRevealFailed));
      }
    }

    return LumeMenuButton(
      buttonKey: const ValueKey('album-more'),
      tooltip: l10n.musicAlbumMore,
      icon: Icon(LumeIcons.ellipsis, size: 20, color: context.lume.textPrimary),
      entries: [
        LumeMenuItem(
          id: 'album-play-next',
          label: l10n.musicPlayNext,
          onSelected: () => unawaited(playSongsNext(context, ref, tracks)),
        ),
        LumeMenuItem(
          id: 'album-add-to-queue',
          label: l10n.musicAddToQueue,
          onSelected: () => unawaited(queueSongs(context, ref, tracks)),
        ),
        LumeSubmenu(
          id: 'album-playlist',
          label: l10n.musicAddToPlaylist,
          children: [
            LumeMenuItem(
              id: 'album-new-playlist',
              label: '${l10n.musicNewPlaylist}…',
              onSelected: () =>
                  unawaited(addSongsToNewPlaylist(context, ref, tracks)),
            ),
            if (playlists.isNotEmpty) const LumeMenuDivider(),
            for (final playlist in playlists)
              LumeMenuItem(
                id: 'album-playlist-${playlist.id}',
                label: playlist.name,
                onSelected: () => unawaited(
                  addSongsToPlaylist(
                    context,
                    ref,
                    tracks,
                    playlist.id,
                    playlist.name,
                  ),
                ),
              ),
          ],
        ),
        const LumeMenuDivider(),
        LumeMenuItem(
          id: 'album-show-in-folder',
          label: l10n.musicShowInFolder,
          onSelected: () => unawaited(showInFolder()),
        ),
      ],
    );
  }
}
