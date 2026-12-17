import 'dart:ui' show lerpDouble;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/album_art.dart';
import 'package:lume/data/db/database.dart' show Track;
import 'package:material_ui/material_ui.dart';

/// The two places the cover rests (D-16): in the mini bar and in Now
/// Playing.
enum CoverSpotKind { miniBar, nowPlaying }

/// Where the cover sits in the mini bar and in Now Playing, so it can move
/// between the two when Now Playing opens and closes. The newest spot of
/// each kind counts, so a view fading out doesn't clash with one fading
/// in.
class CoverSpots {
  final _spots = <CoverSpotKind, BuildContext>{};

  BuildContext? operator [](CoverSpotKind kind) => _spots[kind];

  void _put(CoverSpotKind kind, BuildContext context) => _spots[kind] = context;

  void _drop(CoverSpotKind kind, BuildContext context) {
    if (identical(_spots[kind], context)) _spots.remove(kind);
  }

  /// The [kind] spot's box in [ancestor]'s coordinates, or null when
  /// there is none laid out.
  Rect? rectOf(CoverSpotKind kind, RenderObject? ancestor) {
    final context = _spots[kind];
    if (context == null || !context.mounted) return null;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    if (ancestor != null && !ancestor.attached) return null;
    return box.localToGlobal(Offset.zero, ancestor: ancestor) & box.size;
  }
}

final coverSpotsProvider = Provider<CoverSpots>((ref) => CoverSpots());

/// Whether the cover is on the move. The real covers hide meanwhile, so
/// only the moving one shows.
class CoverFlightController extends Notifier<bool> {
  @override
  bool build() => false;

  // ignore: use_setters_to_change_properties
  void set({required bool flying}) => state = flying;
}

final coverFlightProvider = NotifierProvider<CoverFlightController, bool>(
  CoverFlightController.new,
);

/// One of the two places the cover rests. Hidden while the cover moves.
class CoverSpot extends ConsumerStatefulWidget {
  const CoverSpot({required this.kind, required this.child, super.key});

  final CoverSpotKind kind;
  final Widget child;

  @override
  ConsumerState<CoverSpot> createState() => _CoverSpotState();
}

class _CoverSpotState extends ConsumerState<CoverSpot> {
  late final CoverSpots _spots = ref.read(coverSpotsProvider);

  @override
  void dispose() {
    _spots._drop(widget.kind, context);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _spots._put(widget.kind, context);
    final flying = ref.watch(coverFlightProvider);
    return Opacity(opacity: flying ? 0 : 1, child: widget.child);
  }
}

/// The cover as it moves: from [from] to [to] with its corners rounding
/// from [fromRadius] to [toRadius], along [progress].
class CoverFlight extends StatelessWidget {
  const CoverFlight({
    required this.track,
    required this.from,
    required this.to,
    required this.fromRadius,
    required this.toRadius,
    required this.progress,
    super.key,
  });

  final Track track;
  final Rect from;
  final Rect to;
  final double fromRadius;
  final double toRadius;
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: progress,
    builder: (context, _) {
      final t = LumeMotion.baseCurve.transform(progress.value);
      final rect = Rect.lerp(from, to, t)!;
      return Positioned.fromRect(
        rect: rect,
        child: IgnorePointer(
          child: AlbumArt(
            key: const Key('cover-flight'),
            artHash: track.artHash,
            seed: albumArtSeed(track.album, track.albumArtist),
            size: rect.width,
            radius: lerpDouble(fromRadius, toRadius, t)!,
          ),
        ),
      );
    },
  );
}
