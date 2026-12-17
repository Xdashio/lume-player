import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/lume_mark.dart';
import 'package:lume/services/cover_art.dart';
import 'package:lume/services/library_scanner.dart';
import 'package:lume/services/library_service.dart';
import 'package:material_ui/material_ui.dart';

/// Which kind of art to make up when there is no cover (P8-10).
enum ArtKind {
  /// A disc on a tinted tile, for albums and songs.
  album,

  /// Initials on a tinted circle, for artists.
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
    super.key,
  });

  /// The album's `art_hash`; null shows [PlaceholderArt].
  final String? artHash;

  /// What the made-up art is drawn from: an album key ([albumArtSeed]) or
  /// an artist's name. The same seed always gives the same art.
  final String seed;

  final ArtKind kind;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hash = artHash;
    final dir = hash == null ? null : ref.watch(coverArtDirProvider).value;
    final placeholder = PlaceholderArt(seed: seed, kind: kind, size: size);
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

/// One tint of made-up art: a hue on Lume's indigo side of the wheel, and
/// the corner its light comes from.
@immutable
class ArtTint {
  const ArtTint({required this.hue, required this.light, this.neutral = false});

  /// Picks a tint for [seed]; unknown albums and artists get the neutral
  /// grey one, so missing tags read as quiet rather than colourful.
  factory ArtTint.of(String seed) {
    final unknown =
        seed.isEmpty ||
        seed.startsWith('$unknownAlbum\u0000') ||
        seed == unknownArtist;
    final hash = stableHash(seed);
    return ArtTint(
      hue: hues[hash % hues.length],
      light: lights[(hash ~/ hues.length) % lights.length],
      neutral: unknown,
    );
  }

  /// Eight hues around Lume's accent (indigo 236°), kept dusky so real
  /// covers still stand out next to them.
  static const hues = <double>[236, 258, 212, 282, 196, 248, 302, 224];

  /// Where the light falls from.
  static const lights = <Alignment>[
    Alignment.topLeft,
    Alignment.topCenter,
    Alignment.topRight,
    Alignment.centerLeft,
  ];

  final double hue;
  final Alignment light;
  final bool neutral;

  double get _saturation => neutral ? 0.05 : 0.34;

  /// The lit corner of the tile.
  Color get top =>
      HSLColor.fromAHSL(1, hue, _saturation, neutral ? 0.22 : 0.3).toColor();

  /// The far corner of the tile.
  Color get bottom => HSLColor.fromAHSL(
    1,
    (hue + 18) % 360,
    _saturation + 0.04,
    neutral ? 0.13 : 0.15,
  ).toColor();

  /// The disc label, and the artist initials' glow.
  Color get label => HSLColor.fromAHSL(
    1,
    hue,
    neutral ? 0.06 : 0.45,
    neutral ? 0.42 : 0.62,
  ).toColor();

  @override
  bool operator ==(Object other) =>
      other is ArtTint &&
      other.hue == hue &&
      other.light == light &&
      other.neutral == neutral;

  @override
  int get hashCode => Object.hash(hue, light, neutral);
}

/// Branded art for anything without a cover (P8-10, replaces the plain
/// grey square): a disc with the Lume beam on its label for albums and
/// songs, initials for artists. Varies by [seed] so lists aren't uniform.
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
    final tint = ArtTint.of(seed);
    final tile = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: tint.light,
          end: -tint.light,
          colors: [tint.top, tint.bottom],
        ),
      ),
      child: SizedBox.square(dimension: size),
    );
    return SizedBox.square(
      dimension: size,
      child: Stack(
        fit: StackFit.expand,
        children: [
          tile,
          if (kind == ArtKind.album)
            CustomPaint(painter: DiscPainter(tint: tint))
          else
            _ArtistFace(name: seed, tint: tint, size: size),
        ],
      ),
    );
  }
}

/// A record seen from above: grooves, a sheen on the side the light comes
/// from, and a label carrying the Lume beam.
class DiscPainter extends CustomPainter {
  const DiscPainter({required this.tint});

  final ArtTint tint;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = size.center(Offset.zero);
    final small = s < 40;
    canvas.drawCircle(
      center,
      s * 0.36,
      Paint()..color = const Color(0x47000000),
    );
    if (!small) {
      final groove = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1, s * 0.006)
        ..color = const Color(0x12FFFFFF);
      for (final r in [0.31, 0.26, 0.21]) {
        canvas.drawCircle(center, s * r, groove);
      }
      // The sheen faces the tile's light.
      final towardLight = math.atan2(tint.light.y, tint.light.x);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: s * 0.285),
        towardLight - 0.45,
        0.9,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.03
          ..strokeCap = StrokeCap.round
          ..color = const Color(0x1AFFFFFF),
      );
    }
    final labelRadius = s * (small ? 0.16 : 0.135);
    canvas.drawCircle(center, labelRadius, Paint()..color = tint.label);
    // The Lume mark on the label, its 100-unit box fitted inside the label.
    final markSide = labelRadius * 1.5;
    canvas
      ..save()
      ..translate(center.dx - markSide / 2, center.dy - markSide / 2);
    LumeMarkPainter(
      color: tint.neutral ? const Color(0xCCFFFFFF) : const Color(0xF2FFFFFF),
    ).paint(canvas, Size.square(markSide));
    canvas.restore();
  }

  @override
  bool shouldRepaint(DiscPainter oldDelegate) => oldDelegate.tint != tint;
}

class _ArtistFace extends StatelessWidget {
  const _ArtistFace({
    required this.name,
    required this.tint,
    required this.size,
  });

  final String name;
  final ArtTint tint;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (tint.neutral) {
      return Center(
        child: Icon(
          LucideIcons.user,
          size: size * 0.38,
          color: context.lume.textTertiary,
        ),
      );
    }
    return Center(
      child: Text(
        initialsOf(name),
        maxLines: 1,
        style: LumeType.titleL.copyWith(
          fontSize: size * 0.34,
          height: 1,
          letterSpacing: 0,
          color: const Color(0xE6FFFFFF),
          shadows: [Shadow(color: tint.label, blurRadius: size * 0.2)],
        ),
      ),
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
