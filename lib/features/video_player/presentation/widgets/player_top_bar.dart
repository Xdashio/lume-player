import 'package:lume/core/filename_parser.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/home/presentation/video_labels.dart';
import 'package:lume/features/video_player/presentation/widgets/control_button.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// The name to show for the video at [media] (a path or file:// URI):
/// its title without release tags, then the episode or the year, like
/// "Kitchen Stories · S1 E1" (V-01, UX-03).
String videoName(AppLocalizations l10n, String media) {
  final path = media.startsWith('file://')
      ? Uri.parse(media).toFilePath()
      : media;
  final parsed = parseFileName(path);
  final title = parsed.title.isEmpty
      ? p.basenameWithoutExtension(path)
      : parsed.title;
  final detail = videoDetail(l10n, parsed);
  return detail == null ? title : '$title · $detail';
}

/// The video's name to show over the picture, or null.
///
/// Shown only while a loaded video is paused: no text sits on top of a
/// playing video.
String? pausedTitle(PlayerState state, AppLocalizations l10n) {
  final media = state.media;
  if (media == null || media.isEmpty || state.playing || !state.isLoaded) {
    return null;
  }
  final name = videoName(l10n, media);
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
                icon: LumeIcons.arrowLeft,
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
