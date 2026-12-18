import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_mark.dart';
import 'package:lume/services/cover_art.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:lume/services/library_service.dart';
import 'package:material_ui/material_ui.dart';

/// Which kind of cover to draw when there is no picture (D-15).
enum ArtKind {
  /// The title in type, for albums and songs.
  album,

  /// Initials, for artists.
  artist,
}

/// A square album cover from the art cache (P5-02), or made-up art when the
/// album has none, the cache isn't ready, or the file is gone.
class AlbumArt extends ConsumerWidget {
  const AlbumArt({
    required this.artHash,
    this.seed = '',
    this.kind = ArtKind.album,
    this.size = 48,
    this.radius = LumeRadius.sm,
    this.artHashes = const [],
    super.key,
  });

  /// The album's `art_hash`; null shows [PlaceholderArt].
  final String? artHash;

  /// Two or more covers make a [CoverMosaic] in place of [artHash]: an
  /// artist's albums (D-15).
  final List<String> artHashes;

  /// What the made-up art is drawn from: an album key ([albumArtSeed]) or
  /// an artist's name. The same seed always gives the same art.
  final String seed;

  final ArtKind kind;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final placeholder = PlaceholderArt(seed: seed, kind: kind, size: size);
    if (artHashes.length > 1) {
      return CoverMosaic(
        artHashes: artHashes,
        fallback: placeholder,
        size: size,
        radius: radius,
      );
    }
    final hash = artHash;
    final dir = hash == null ? null : ref.watch(coverArtDirProvider).value;
    final Widget child;
    if (hash == null || dir == null) {
      child = placeholder;
    } else {
      final pixels = (size * MediaQuery.devicePixelRatioOf(context)).round();
      child = Image.file(
        coverFile(dir, hash),
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: pixels,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => placeholder,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(dimension: size, child: child),
    );
  }
}

/// The seed for an album's made-up art, the same for its card, its page,
/// its songs and the mini bar.
String albumArtSeed(String album, String albumArtist) =>
    '$album\u0000$albumArtist';

/// FNV-1a over UTF-16 code units: stable across runs and platforms, unlike
/// `String.hashCode`.
int stableHash(String value) {
  var hash = 0x811C9DC5;
  for (final unit in value.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xFFFFFFFF;
  }
  return hash;
}

/// The pigment a drawn cover sits on (D-15): one of
/// [LumeDrawnArt.pigments] picked by a hash of [seed], or
/// [LumeDrawnArt.unknown] for unknown albums and artists, so missing tags
/// read as quiet rather than colourful.
Color pigmentOf(String seed) {
  if (isUnknownSeed(seed)) return LumeDrawnArt.unknown;
  const pigments = LumeDrawnArt.pigments;
  return pigments[stableHash(seed) % pigments.length];
}

/// Whether [seed] names no album or artist Lume knows.
bool isUnknownSeed(String seed) =>
    seed.isEmpty ||
    seed.startsWith('$unknownAlbum\u0000') ||
    seed == unknownArtist;

/// A cover Lume draws for anything without a picture (D-15, replaces the
/// P8-10 disc): the album title set in type on its pigment, the artist
/// above it and the Lume mark in the corner. Small covers show the
/// title's first letter; artists show their initials. The same [seed]
/// always draws the same cover.
class PlaceholderArt extends StatelessWidget {
  const PlaceholderArt({
    this.seed = '',
    this.kind = ArtKind.album,
    this.size = 48,
    super.key,
  });

  final String seed;
  final ArtKind kind;
  final double size;

  @override
  Widget build(BuildContext context) {
    final unknown = isUnknownSeed(seed);
    return ColoredBox(
      color: pigmentOf(seed),
      child: SizedBox.square(
        dimension: size,
        // Unknown ones are drawn like the rest, on the quiet grey (UX-08):
        // an album's cover says "Unknown Album", an artist's a "?".
        child: switch (kind) {
          ArtKind.artist when unknown => _Letters(text: '?', size: size),
          ArtKind.artist => _Letters(text: initialsOf(seed), size: size),
          ArtKind.album when seed.isEmpty => Center(
            child: LumeMark.glyph(
              size: size * 0.36,
              color: LumeDrawnArt.ink.withValues(alpha: 0.45),
            ),
          ),
          ArtKind.album => _TypeFace(seed: seed, size: size),
        },
      ),
    );
  }
}

/// The title, artist and mark of a drawn album cover, or its first
/// letter when small. Painted, not laid out as text: a cover is a
/// picture, and its card already says what it is.
class _TypeFace extends StatelessWidget {
  const _TypeFace({required this.seed, required this.size});

  final String seed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final parts = seed.split('\u0000');
    final title = parts.first.trim();
    final artist = parts.length > 1 ? parts[1].trim() : '';
    if (size < LumeDrawnArt.fullFrom) {
      return _Letters(
        text: initialsOf(title).characters.take(1).string,
        size: size,
      );
    }
    final inset = size * LumeDrawnArt.inset;
    final mark = size * LumeDrawnArt.mark;
    return Padding(
      padding: EdgeInsets.all(inset),
      child: Stack(
        fit: StackFit.expand,
        children: [
          CustomPaint(
            painter: TypeCoverPainter(
              title: title,
              artist: artist,
              size: size,
              markRoom: mark + inset / 2,
            ),
          ),
          Align(
            alignment: Alignment.topRight,
            child: LumeMark.glyph(
              size: mark,
              color: LumeDrawnArt.ink.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

/// A drawn cover's [title], laid out [width] wide for a cover [size]
/// across. A long title steps down in size until it fits in three lines,
/// so words aren't cut ("Album Tit…"); only past
/// [LumeDrawnArt.titleSmallest] does it end, after a whole word, with an
/// ellipsis (UX-08). The caller disposes it.
@visibleForTesting
TextPainter drawnTitle(String title, double size, double width) {
  TextPainter at(double titleSize, [String? text]) => TextPainter(
    text: TextSpan(
      text: text ?? title,
      style: LumeType.titleL.copyWith(
        fontSize: titleSize,
        fontWeight: FontWeight.w800,
        height: 1.05,
        letterSpacing: -0.02 * titleSize,
        color: LumeDrawnArt.ink,
      ),
    ),
    maxLines: 3,
    ellipsis: '…',
    textDirection: TextDirection.ltr,
  )..layout(maxWidth: width);
  final largest = size * LumeDrawnArt.title;
  var titleSize = largest;
  var painter = at(titleSize);
  while (painter.didExceedMaxLines &&
      titleSize * 0.9 >= largest * LumeDrawnArt.titleSmallest) {
    painter.dispose();
    titleSize *= 0.9;
    painter = at(titleSize);
  }
  // Still too long at the smallest size: drop whole words, never half
  // of one ("Goes On and O…").
  final words = title.split(' ');
  while (painter.didExceedMaxLines && words.length > 1) {
    words.removeLast();
    painter.dispose();
    painter = at(titleSize, '${words.join(' ')}…');
  }
  return painter;
}

/// Paints a drawn cover's artist at the top left and title at the bottom
/// left, inside its padding.
class TypeCoverPainter extends CustomPainter {
  const TypeCoverPainter({
    required this.title,
    required this.artist,
    required this.size,
    required this.markRoom,
  });

  final String title;
  final String artist;

  /// The whole cover's side, which the type is sized from.
  final double size;

  /// Room kept right of the artist for the mark.
  final double markRoom;

  @override
  void paint(Canvas canvas, Size box) {
    final artistText = TextPainter(
      text: TextSpan(
        text: artist,
        style: LumeType.caption.copyWith(
          fontSize: size * LumeDrawnArt.artist,
          fontWeight: FontWeight.w600,
          height: 1.2,
          color: LumeDrawnArt.ink.withValues(alpha: 0.75),
        ),
      ),
      maxLines: 1,
      ellipsis: '…',
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: math.max(0, box.width - markRoom));
    final titleText = drawnTitle(title, size, box.width);
    artistText.paint(canvas, Offset.zero);
    titleText.paint(canvas, Offset(0, box.height - titleText.height));
    artistText.dispose();
    titleText.dispose();
  }

  @override
  bool shouldRepaint(TypeCoverPainter old) =>
      old.title != title ||
      old.artist != artist ||
      old.size != size ||
      old.markRoom != markRoom;
}

/// One or two letters set large in the middle: a small album cover's
/// first letter, or an artist's initials.
class _Letters extends StatelessWidget {
  const _Letters({required this.text, required this.size});

  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: LettersPainter(text: text, size: size),
  );
}

/// Paints [text] large and centred: a small cover's letter or an artist's
/// initials.
class LettersPainter extends CustomPainter {
  const LettersPainter({required this.text, required this.size});

  final String text;
  final double size;

  @override
  void paint(Canvas canvas, Size box) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: LumeType.titleL.copyWith(
          fontSize: size * (text.characters.length > 1 ? 0.34 : 0.44),
          fontWeight: FontWeight.w800,
          height: 1,
          letterSpacing: 0,
          color: LumeDrawnArt.ink,
        ),
      ),
      maxLines: 1,
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      box.center(Offset.zero) - Offset(painter.width / 2, painter.height / 2),
    );
    painter.dispose();
  }

  @override
  bool shouldRepaint(LettersPainter old) =>
      old.text != text || old.size != size;
}

/// Up to four covers in one square (D-15): one fills it, two sit side by
/// side, three put the first on the left and two stacked on the right,
/// four make a 2x2 grid. For artists (their albums) and playlists.
class CoverMosaic extends ConsumerWidget {
  const CoverMosaic({
    required this.artHashes,
    required this.fallback,
    this.size = 48,
    this.radius = LumeRadius.sm,
    super.key,
  });

  /// The covers, first four used.
  final List<String> artHashes;

  /// Shown when there is no cover, the cache isn't ready, or a file is
  /// gone.
  final Widget fallback;

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dir = ref.watch(coverArtDirProvider).value;
    final hashes = artHashes.take(4).toList();
    final Widget child;
    if (dir == null || hashes.isEmpty) {
      child = fallback;
    } else {
      final ratio = MediaQuery.devicePixelRatioOf(context);
      Widget cover(String hash, double side) => Image.file(
        coverFile(dir, hash),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: (side * ratio).round(),
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => fallback,
      );
      final half = size / 2;
      child = switch (hashes.length) {
        1 => cover(hashes[0], size),
        2 => Row(
          children: [
            for (final hash in hashes) Expanded(child: cover(hash, size)),
          ],
        ),
        3 => Row(
          children: [
            Expanded(child: cover(hashes[0], size)),
            Expanded(
              child: Column(
                children: [
                  Expanded(child: cover(hashes[1], half)),
                  Expanded(child: cover(hashes[2], half)),
                ],
              ),
            ),
          ],
        ),
        _ => Column(
          children: [
            for (final row in [hashes.sublist(0, 2), hashes.sublist(2, 4)])
              Expanded(
                child: Row(
                  children: [
                    for (final hash in row) Expanded(child: cover(hash, half)),
                  ],
                ),
              ),
          ],
        ),
      };
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox.square(dimension: size, child: child),
    );
  }
}

/// Up to two initials from [name]: the first letters of its first and last
/// words ("Ama Owusu" → "AO", "Akos" → "A").
String initialsOf(String name) {
  final words = name
      .split(RegExp(r'\s+'))
      .where(
        (w) =>
            w.isNotEmpty && RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(w),
      )
      .toList();
  if (words.isEmpty) return '';
  String first(String word) {
    final letter = RegExp(r'[\p{L}\p{N}]', unicode: true).firstMatch(word)!;
    return letter.group(0)!.toUpperCase();
  }

  return words.length == 1
      ? first(words.first)
      : first(words.first) + first(words.last);
}
