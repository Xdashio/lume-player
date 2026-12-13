import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/features/music_library/application/library_views.dart';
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
    final tracks = ref.watch(albumTracksProvider(albumId)).value ?? const [];
    if (!album.hasValue) return const _Page(children: []);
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
      children: [
        _DetailHeader(
          art: AlbumArt(
            artHash: summary.artHash,
            size: LumeSizes.detailArt,
            radius: LumeRadius.md,
          ),
          kind: l10n.musicSortAlbum,
          title: summary.title,
          subtitle: summary.albumArtist,
          facts: facts,
        ),
        const SizedBox(height: LumeSpacing.xxl),
        for (final track in tracks)
          TrackRow(
            key: ValueKey(track.id),
            track: track,
            number: track.trackNo,
            showAlbum: false,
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
    final albums = ref.watch(artistAlbumsProvider(artistId)).value ?? const [];
    final tracks = ref.watch(artistTracksProvider(artistId)).value ?? const [];
    if (!artist.hasValue) return const _Page(children: []);
    final summary = artist.requireValue;
    if (summary == null) return _Gone(message: l10n.musicArtistGone);
    return _Page(
      children: [
        _DetailHeader(
          art: AlbumArt(
            artHash: summary.artHash,
            size: LumeSizes.detailArt,
            radius: LumeSizes.detailArt / 2,
          ),
          kind: l10n.musicSortArtist,
          title: summary.name,
          facts: [
            l10n.musicAlbumCount(albums.length),
            l10n.musicSongCount(summary.trackCount),
          ].join(' · '),
        ),
        if (albums.isNotEmpty) ...[
          const SizedBox(height: LumeSpacing.xxl),
          _SectionTitle(l10n.musicAlbumsHeading),
          LayoutBuilder(
            builder: (context, constraints) {
              final grid = cardGrid(constraints.maxWidth);
              return Wrap(
                spacing: LumeSpacing.lg,
                runSpacing: LumeSpacing.xl,
                children: [
                  for (final album in albums)
                    SizedBox(
                      width: grid.cardWidth,
                      height: grid.cardWidth + LumeSizes.albumCardText,
                      child: AlbumCard(album: album),
                    ),
                ],
              );
            },
          ),
        ],
        const SizedBox(height: LumeSpacing.xxl),
        _SectionTitle(l10n.musicSongsHeading),
        for (final (index, track) in tracks.indexed)
          TrackRow(key: ValueKey(track.id), track: track, number: index + 1),
      ],
    );
  }
}

/// A scrolling page with a back button.
class _Page extends StatelessWidget {
  const _Page({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          LumeSpacing.xxxl,
          LumeSpacing.lg,
          LumeSpacing.xxxl,
          LumeSpacing.xxl,
        ),
        children: [
          const Align(alignment: Alignment.centerLeft, child: _BackButton()),
          const SizedBox(height: LumeSpacing.sm),
          ...children,
        ],
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: AppLocalizations.of(context).musicBack,
      color: LumeColors.textSecondary,
      icon: const Icon(LucideIcons.arrowLeft, size: 20),
      onPressed: () => context.canPop() ? context.pop() : context.go('/music'),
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

class _DetailHeader extends StatelessWidget {
  const _DetailHeader({
    required this.art,
    required this.kind,
    required this.title,
    required this.facts,
    this.subtitle,
  });

  final Widget art;
  final String kind;
  final String title;
  final String? subtitle;
  final String facts;

  @override
  Widget build(BuildContext context) {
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
                kind.toUpperCase(),
                style: LumeType.caption.copyWith(
                  color: LumeColors.textTertiary,
                ),
              ),
              const SizedBox(height: LumeSpacing.xs),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: LumeType.titleL.copyWith(
                  color: LumeColors.textPrimary,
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
                    color: LumeColors.textSecondary,
                  ),
                ),
              const SizedBox(height: LumeSpacing.sm),
              Text(
                facts,
                style: LumeType.caption.copyWith(
                  color: LumeColors.textSecondary,
                ),
              ),
              const SizedBox(height: LumeSpacing.lg),
              // Playback is wired in P6: until then the buttons say so.
              Tooltip(
                message: l10n.musicComingSoon,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FilledButton.icon(
                      onPressed: null,
                      icon: const Icon(LucideIcons.play, size: 18),
                      label: Text(l10n.musicPlay),
                    ),
                    const SizedBox(width: LumeSpacing.md),
                    OutlinedButton.icon(
                      onPressed: null,
                      icon: const Icon(LucideIcons.shuffle, size: 18),
                      label: Text(l10n.musicShuffle),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: LumeSpacing.md),
      child: Text(
        text,
        style: LumeType.title.copyWith(color: LumeColors.textPrimary),
      ),
    );
  }
}
