import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/services/cover_art.dart';
import 'package:lume/services/library_service.dart';
import 'package:material_ui/material_ui.dart';

/// A square album cover from the art cache (P5-02), or a placeholder
/// when the album has none, the cache isn't ready, or the file is gone.
class AlbumArt extends ConsumerWidget {
  const AlbumArt({
    required this.artHash,
    this.size = 48,
    this.radius = LumeRadius.sm,
    super.key,
  });

  /// The album's `art_hash`; null shows the placeholder.
  final String? artHash;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hash = artHash;
    final dir = hash == null ? null : ref.watch(coverArtDirProvider).value;
    final placeholder = AlbumArtPlaceholder(size: size);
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

/// The art shown for an album without a cover: a tile with a disc.
class AlbumArtPlaceholder extends StatelessWidget {
  const AlbumArtPlaceholder({this.size = 48, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [context.lume.tileHover, context.lume.tile],
        ),
      ),
      child: SizedBox.square(
        dimension: size,
        child: Center(
          child: Icon(
            LucideIcons.discAlbum,
            size: size * 0.4,
            color: context.lume.textTertiary,
          ),
        ),
      ),
    );
  }
}
