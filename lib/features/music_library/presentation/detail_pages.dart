import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/shell/nav_history.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/tag_style.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/music_library/application/library_views.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/library_cards.dart';
import 'package:lume/features/music_library/presentation/music_screen.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// An album's page (docs/07 — Music): art, title, artist, year, song
/// count and length, Play and Shuffle, then its songs in order.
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
    return _Page(
      storageKey: 'album-$albumId',
      children: [
        _DetailHeader(
          art: AlbumArt(
            artHash: summary.artHash,
            seed: albumArtSeed(summary.title, summary.albumArtist),
            size: LumeSizes.detailArt,
            radius: LumeRadius.md,
          ),
          kind: l10n.musicSortAlbum,
          title: summary.title,
          subtitle: summary.albumArtist,
          facts: facts,
          tracks: tracks,
        ),
        const SizedBox(height: LumeSpacing.xxl),
        for (final (index, track) in tracks.indexed)
          TrackRow(
            key: ValueKey(track.id),
            track: track,
            number: track.trackNo,
            showAlbum: false,
            onPlay: () => _play(ref, tracks, index),
          ),
      ],
    );
  }
}

/// An artist's page: art, name, album and song counts, Play and
/// Shuffle, their albums, then all their songs.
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
    return _Page(
      storageKey: 'artist-$artistId',
      children: [
        _DetailHeader(
          art: AlbumArt(
            artHash: summary.artHash,
            seed: summary.name,
            kind: ArtKind.artist,
            size: LumeSizes.detailArt,
            radius: LumeSizes.detailArt / 2,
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
          const SizedBox(height: LumeSpacing.xxl),
          SectionTitle(l10n.musicAlbumsHeading),
          CardWrap(
            children: [for (final album in albums) AlbumCard(album: album)],
          ),
        ],
        const SizedBox(height: LumeSpacing.xxl),
        SectionTitle(l10n.musicSongsHeading),
        for (final (index, track) in tracks.indexed)
          TrackRow(
            key: ValueKey(track.id),
            track: track,
            number: index + 1,
            onPlay: () => _play(ref, tracks, index),
          ),
      ],
    );
  }
}

/// A scrolling detail page. The toolbar's trail and Back lead out of it
/// (D-05), and its scroll offset comes back when the user returns.
class _Page extends StatelessWidget {
  const _Page({required this.children, this.storageKey});

  final List<Widget> children;

  /// Names this page's saved scroll offset; none for a page that is gone.
  final String? storageKey;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageStorage(
        bucket: navPageStorage,
        child: ListView(
          key: storageKey == null ? null : PageStorageKey(storageKey),
          padding: LumeLayout.subPagePadding.copyWith(bottom: LumeSpacing.xxl),
          children: children,
        ),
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
        MusicEmptyState(icon: LucideIcons.discAlbum, title: message),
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
  });

  /// The songs Play and Shuffle play.
  final List<Track> tracks;

  final Widget art;
  final String kind;
  final String title;
  final String? subtitle;
  final String facts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final subtitle = this.subtitle;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        art,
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
              const SizedBox(height: LumeSpacing.lg),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    onPressed: tracks.isEmpty
                        ? null
                        : () => _play(ref, tracks, 0),
                    icon: const Icon(LucideIcons.play, size: 18),
                    label: Text(l10n.musicPlay),
                    // The one amber button: Play (D-02).
                    style: FilledButton.styleFrom(
                      backgroundColor: context.lume.accent,
                      foregroundColor: context.lume.onAccent,
                    ),
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  OutlinedButton.icon(
                    onPressed: tracks.isEmpty
                        ? null
                        : () => unawaited(
                            ref
                                .read(musicPlaybackProvider.notifier)
                                .play(tracks, shuffle: true),
                          ),
                    icon: const Icon(LucideIcons.shuffle, size: 18),
                    label: Text(l10n.musicShuffle),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
