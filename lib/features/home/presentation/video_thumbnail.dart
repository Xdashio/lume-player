import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:material_ui/material_ui.dart';

/// A played video's saved frame, or a film icon on a tile until there
/// is one.
class VideoThumbnail extends StatelessWidget {
  /// Creates the thumbnail of [video].
  const VideoThumbnail({
    required this.video,
    this.iconSize = LumeSizes.dropZoneIcon,
    super.key,
  });

  /// The video.
  final RecentVideo video;

  /// Size of the placeholder's icon.
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: context.lume.tile,
      child: Center(
        child: Icon(
          LumeIcons.film,
          size: iconSize,
          color: context.lume.textTertiary,
        ),
      ),
    );
    final file = video.thumbnail;
    if (file == null) return placeholder;
    return Image.file(
      file,
      fit: BoxFit.cover,
      cacheWidth: LumeSizes.recentThumbnailDecode,
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
}
