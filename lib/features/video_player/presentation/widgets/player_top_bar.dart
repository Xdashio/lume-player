import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/presentation/widgets/control_button.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// The video's name to show over the picture, or null.
///
/// Shown only while a loaded video is paused: no text sits on top of a
/// playing video.
String? pausedTitle(PlayerState state) {
  final media = state.media;
  if (media == null || media.isEmpty || state.playing || !state.isLoaded) {
    return null;
  }
  final path = media.startsWith('file://')
      ? Uri.parse(media).toFilePath()
      : media;
  final name = p.basenameWithoutExtension(path);
  return name.isEmpty ? null : name;
}

/// Player top bar: back button on the left, the video's name next to it
/// when [title] is set.
class PlayerTopBar extends StatelessWidget {
  const PlayerTopBar({
    required this.backTooltip,
    required this.onBack,
    this.title,
    super.key,
  });

  final String backTooltip;
  final VoidCallback onBack;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return Align(
      alignment: Alignment.topLeft,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: LumeSpacing.lg,
            vertical: LumeSpacing.md,
          ),
          child: Row(
            children: [
              ControlButton(
                icon: LucideIcons.arrowLeft,
                tooltip: backTooltip,
                onPressed: onBack,
              ),
              if (title != null) ...[
                const SizedBox(width: LumeSpacing.md),
                Expanded(
                  child: Text(
                    title,
                    style: LumeType.title.copyWith(
                      color: context.lume.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
