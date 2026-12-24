import 'dart:async';

import 'package:lume/core/filename_parser.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/application/folder_playlist.dart';
import 'package:lume/features/video_player/presentation/widgets/player_top_bar.dart'
    show videoName;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Shown over the last frame when a video plays to its end (UX-03).
///
/// With a next video in the folder it names it under "Up next" with Next
/// episode (or Next video), Replay and Back. An episode followed by an
/// episode counts down and starts by itself; Cancel stops the count.
/// Without one it says Finished, with Replay and Back.
class EndScreen extends StatefulWidget {
  const EndScreen({
    required this.end,
    required this.onReplay,
    required this.onNext,
    required this.onCancel,
    required this.onBack,
    this.now = DateTime.now,
    super.key,
  });

  final VideoEnd end;
  final VoidCallback onReplay;
  final VoidCallback onNext;
  final VoidCallback onCancel;
  final VoidCallback onBack;

  /// The current time; [DateTime.now] outside tests.
  final DateTime Function() now;

  @override
  State<EndScreen> createState() => _EndScreenState();
}

class _EndScreenState extends State<EndScreen> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _startTicking();
  }

  @override
  void didUpdateWidget(EndScreen old) {
    super.didUpdateWidget(old);
    if (old.end != widget.end) _startTicking();
  }

  void _startTicking() {
    _tick?.cancel();
    _tick = widget.end.startsAt == null
        ? null
        : Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// Whole seconds until the next episode starts, never below zero.
  int _secondsLeft(DateTime startsAt) {
    final ms = startsAt.difference(widget.now()).inMilliseconds;
    return ms <= 0 ? 0 : (ms / 1000).ceil();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final end = widget.end;
    final next = end.next;
    final startsAt = end.startsAt;
    final episode = next != null && parseFileName(next).episode != null;
    // The player is dark in both modes (D-02), so this screen is too.
    return Theme(
      data: lumeTheme(),
      child: Builder(
        builder: (context) => GestureDetector(
          // Clicks here don't reach the video under it.
          behavior: HitTestBehavior.opaque,
          onTap: () {},
          child: ColoredBox(
            color: LumeColors.endScreenScrim,
            child: Padding(
              padding: const EdgeInsets.all(LumeLayout.gutter),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: LumeSizes.endScreenWidth,
                  ),
                  child: Column(
                    key: const ValueKey('end-screen'),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        next == null ? l10n.endFinished : l10n.endUpNextLabel,
                        style: LumeType.caption.copyWith(
                          color: context.lume.textSecondary,
                        ),
                      ),
                      const SizedBox(height: LumeSpacing.xs),
                      Text(
                        videoName(l10n, next ?? end.media),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: LumeType.display.copyWith(
                          color: context.lume.textPrimary,
                        ),
                      ),
                      if (startsAt != null) ...[
                        const SizedBox(height: LumeSpacing.xs),
                        Row(
                          children: [
                            Text(
                              l10n.endUpNext(_secondsLeft(startsAt)),
                              key: const ValueKey('end-countdown'),
                              style: LumeType.body.copyWith(
                                color: context.lume.textSecondary,
                              ),
                            ),
                            const SizedBox(width: LumeSpacing.sm),
                            TextButton(
                              key: const ValueKey('end-cancel'),
                              onPressed: widget.onCancel,
                              child: Text(l10n.endCancel),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: LumeSpacing.lg),
                      Wrap(
                        spacing: LumeSpacing.md,
                        runSpacing: LumeSpacing.sm,
                        children: [
                          if (next != null)
                            FilledButton.icon(
                              key: const ValueKey('end-next'),
                              autofocus: true,
                              onPressed: widget.onNext,
                              icon: const Icon(LumeIcons.skipForward, size: 18),
                              label: Text(
                                episode
                                    ? l10n.endNextEpisode
                                    : l10n.endNextVideo,
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: context.lume.accent,
                                foregroundColor: context.lume.onAccent,
                              ),
                            ),
                          OutlinedButton.icon(
                            key: const ValueKey('end-replay'),
                            autofocus: next == null,
                            onPressed: widget.onReplay,
                            icon: const Icon(LumeIcons.rotateCcw, size: 18),
                            label: Text(l10n.endReplay),
                          ),
                          OutlinedButton(
                            key: const ValueKey('end-back'),
                            onPressed: widget.onBack,
                            child: Text(l10n.playerBack),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
