import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/tag_style.dart';
import 'package:lume/data/db/daos/library_dao.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// An album in a grid (docs/06 — Album card): square art, title, and
/// "album artist · year". Click opens the album; the round Play button
/// that shows on hover plays it (UX-06).
class AlbumCard extends ConsumerWidget {
  const AlbumCard({required this.album, this.subtitle, super.key});

  final AlbumSummary album;

  /// The line under the title; "album artist · year" when null. An
  /// artist's own page shows the year alone (D-10).
  final String? subtitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final line =
        subtitle ??
        [
          album.albumArtist,
          if (album.year != null) '${album.year}',
        ].join(' · ');
    return LibraryCard(
      label: '${album.title}, $line',
      onTap: () => context.push('/music/album/${album.id}'),
      playLabel: l10n.musicPlayAlbum(album.title),
      onPlay: () async {
        final tracks = await ref
            .read(appDatabaseProvider)
            .libraryDao
            .watchAlbumTracks(album.id)
            .first;
        if (tracks.isEmpty) return;
        await ref.read(musicPlaybackProvider.notifier).play(tracks);
      },
      art: (size) => AlbumArt(
        artHash: album.artHash,
        seed: albumArtSeed(album.title, album.albumArtist),
        size: size,
        radius: LumeRadius.md,
      ),
      title: album.title,
      subtitle: line,
    );
  }
}

/// An artist in a grid: round art from one of their albums, name, and
/// song count. Click opens the artist.
class ArtistCard extends StatelessWidget {
  const ArtistCard({required this.artist, super.key});

  final ArtistSummary artist;

  @override
  Widget build(BuildContext context) {
    final songs = AppLocalizations.of(context)
        .musicSongCount(artist.trackCount);
    return LibraryCard(
      label: '${artist.name}, $songs',
      onTap: () => context.push('/music/artist/${artist.id}'),
      art: (size) => AlbumArt(
        artHash: artist.artHash,
        artHashes: artist.artHashes,
        seed: artist.name,
        kind: ArtKind.artist,
        size: size,
        radius: size / 2,
      ),
      title: artist.name,
      // Left-aligned like album names, so the grids read alike (UX-08).
      subtitle: songs,
    );
  }
}

/// A card in a library grid: art, title and one line under it, with a
/// round Play on hover. Albums, artists and playlists share it.
class LibraryCard extends StatefulWidget {
  const LibraryCard({
    required this.label,
    required this.onTap,
    required this.art,
    required this.title,
    required this.subtitle,
    this.onPlay,
    this.playLabel,
    this.trailing,
    super.key,
  });

  /// Beside the title, like a playlist's menu (UX-09).
  final Widget? trailing;

  final String label;
  final VoidCallback onTap;
  final Widget Function(double size) art;
  final String title;
  final String subtitle;

  /// Plays the card's songs from the round button shown on hover.
  final Future<void> Function()? onPlay;
  final String? playLabel;

  @override
  State<LibraryCard> createState() => _LibraryCardState();
}

class _LibraryCardState extends State<LibraryCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final onPlay = widget.onPlay;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Semantics(
        button: true,
        label: widget.label,
        excludeSemantics: true,
        child: FocusRing(
          borderRadius: BorderRadius.circular(LumeRadius.md),
          child: InkWell(
            borderRadius: BorderRadius.circular(LumeRadius.md),
            hoverColor: context.lume.controlHover,
            onTap: widget.onTap,
            onFocusChange: (focused) => setState(() => _hover = focused),
            child: LayoutBuilder(
              builder: (context, constraints) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      widget.art(constraints.maxWidth),
                      if (onPlay != null && _hover)
                        Positioned(
                          right: LumeSpacing.sm,
                          bottom: LumeSpacing.sm,
                          child: _HoverPlay(
                            label: widget.playLabel ?? '',
                            onPlay: onPlay,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: LumeSpacing.sm),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LumeType.bodyStrong.copyWith(
                                color: tagColor(
                                  widget.title,
                                  context.lume.textPrimary,
                                ),
                              ),
                            ),
                            Text(
                              widget.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LumeType.caption.copyWith(
                                color: tagColor(
                                  widget.subtitle,
                                  context.lume.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (widget.trailing case final trailing?)
                        // As tall as the two text lines, so a menu here
                        // keeps the grid's rows the same height.
                        SizedBox(
                          height: LumeSizes.albumCardText - LumeSpacing.sm,
                          child: trailing,
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The round amber Play over a hovered album cover (D-02: Play is amber).
class _HoverPlay extends StatelessWidget {
  const _HoverPlay({required this.label, required this.onPlay});

  final String label;
  final Future<void> Function() onPlay;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: context.lume.accent,
      shape: const CircleBorder(),
      elevation: 2,
      child: InkWell(
        key: const Key('album-card-play'),
        customBorder: const CircleBorder(),
        onTap: () => unawaited(onPlay()),
        child: SizedBox.square(
          dimension: LumeRecent.hoverPlay,
          child: Icon(LumeIcons.play, size: 20, color: context.lume.onAccent),
        ),
      ),
    ),
  );
}

/// Columns of at least [LumeSizes.albumCardMin] that fill [width].
({int columns, double cardWidth}) cardGrid(double width) {
  const gap = LumeSpacing.lg;
  final columns = ((width + gap) / (LumeSizes.albumCardMin + gap))
      .floor()
      .clamp(1, 12);
  return (columns: columns, cardWidth: (width - gap * (columns - 1)) / columns);
}

/// A scrolling grid of cards built by [item].
class CardGrid extends StatelessWidget {
  const CardGrid({
    required this.count,
    required this.item,
    this.padding = EdgeInsets.zero,
    this.storageKey,
    super.key,
  });

  final int count;
  final Widget Function(BuildContext context, int index) item;
  final EdgeInsets padding;

  /// Names the grid's saved scroll offset (D-05).
  final String? storageKey;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final grid = cardGrid(constraints.maxWidth - padding.horizontal);
        return GridView.builder(
          key: storageKey == null ? null : PageStorageKey(storageKey),
          padding: padding,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: grid.columns,
            crossAxisSpacing: LumeSpacing.lg,
            mainAxisSpacing: LumeSpacing.xl,
            mainAxisExtent: grid.cardWidth + LumeSizes.albumCardText,
          ),
          itemCount: count,
          itemBuilder: item,
        );
      },
    );
  }
}

/// Cards laid out like [CardGrid], inside a page that already scrolls
/// (album and artist pages, search results).
class CardWrap extends StatelessWidget {
  const CardWrap({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final grid = cardGrid(constraints.maxWidth);
        return Wrap(
          spacing: LumeSpacing.lg,
          runSpacing: LumeSpacing.xl,
          children: [
            for (final child in children)
              SizedBox(
                width: grid.cardWidth,
                height: grid.cardWidth + LumeSizes.albumCardText,
                child: child,
              ),
          ],
        );
      },
    );
  }
}

/// A heading over a group on a music page ("Albums", "Songs").
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {this.detail, super.key});

  final String text;

  /// A quiet note after the heading on its baseline, like "12 songs ·
  /// 41 min left" (UX-07).
  final Widget? detail;

  @override
  Widget build(BuildContext context) {
    final title = Text(
      text,
      style: LumeType.title.copyWith(color: context.lume.textPrimary),
    );
    final detail = this.detail;
    return Padding(
      padding: const EdgeInsets.only(bottom: LumeSpacing.md),
      child: detail == null
          ? title
          : Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                title,
                const SizedBox(width: LumeSpacing.md),
                Flexible(
                  child: DefaultTextStyle.merge(
                    style: LumeType.caption.copyWith(
                      color: context.lume.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: detail,
                  ),
                ),
              ],
            ),
    );
  }
}
