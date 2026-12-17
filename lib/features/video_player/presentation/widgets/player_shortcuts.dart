import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/features/video_player/application/folder_playlist.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/features/video_player/presentation/track_labels.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

// ------------------------------------------------------------------ intents

/// Play / pause (Space, K).
class PlayPauseIntent extends Intent {
  const PlayPauseIntent();
}

/// Seek by the settings' seek step (←/→), [direction] -1 or +1.
class SeekStepIntent extends Intent {
  const SeekStepIntent(this.direction);
  final int direction;
}

/// Seek by a fixed [seconds] (J/L ±10, Shift+←/→ ±60).
class SeekByIntent extends Intent {
  const SeekByIntent(this.seconds);
  final int seconds;
}

/// Jump to [tenths] × 10% of the video (0–9).
class SeekPercentIntent extends Intent {
  const SeekPercentIntent(this.tenths);
  final int tenths;
}

/// One frame forward or back while paused (. and ,).
class FrameStepIntent extends Intent {
  const FrameStepIntent({required this.forward});
  final bool forward;
}

/// Volume ±[volumeStep] (↑/↓), [direction] -1 or +1.
class VolumeIntent extends Intent {
  const VolumeIntent(this.direction);
  final int direction;
}

/// Mute on/off (M).
class MuteIntent extends Intent {
  const MuteIntent();
}

/// Fullscreen on/off (F).
class FullscreenIntent extends Intent {
  const FullscreenIntent();
}

/// Close panel → exit fullscreen → exit mini-player (Esc). Only fullscreen
/// exists so far.
class EscapeIntent extends Intent {
  const EscapeIntent();
}

/// Subtitles on/off (C).
class ToggleSubtitlesIntent extends Intent {
  const ToggleSubtitlesIntent();
}

/// Next subtitle track (V).
class CycleSubtitleIntent extends Intent {
  const CycleSubtitleIntent();
}

/// Next audio track (B).
class CycleAudioIntent extends Intent {
  const CycleAudioIntent();
}

/// Subtitle offset by [seconds] (Z/X ±0.1, Shift+Z/X ±1).
class SubtitleOffsetIntent extends Intent {
  const SubtitleOffsetIntent(this.seconds);
  final double seconds;
}

/// Speed one step down or up (the bracket keys).
class SpeedStepIntent extends Intent {
  const SpeedStepIntent(this.direction);
  final int direction;
}

/// Speed back to 1x (Backspace).
class SpeedResetIntent extends Intent {
  const SpeedResetIntent();
}

/// Next / previous video: the files opened together, or the video's
/// folder (N / Shift+N).
class PlaylistIntent extends Intent {
  const PlaylistIntent({required this.next});
  final bool next;
}

/// Save a screenshot to `<Pictures>/Lume` (S).
class ScreenshotIntent extends Intent {
  const ScreenshotIntent();
}

/// Mini-player on/off (P).
class MiniPlayerIntent extends Intent {
  const MiniPlayerIntent();
}

/// Settings panel on/off (G).
class SettingsPanelIntent extends Intent {
  const SettingsPanelIntent();
}

// ---------------------------------------------------------------- key map

/// Video player keys (docs/08 — Video player).
final Map<ShortcutActivator, Intent> playerShortcuts = {
  const SingleActivator(LogicalKeyboardKey.space): const PlayPauseIntent(),
  const SingleActivator(LogicalKeyboardKey.keyK): const PlayPauseIntent(),
  const SingleActivator(LogicalKeyboardKey.arrowLeft): const SeekStepIntent(-1),
  const SingleActivator(LogicalKeyboardKey.arrowRight): const SeekStepIntent(1),
  const SingleActivator(LogicalKeyboardKey.keyJ): const SeekByIntent(-10),
  const SingleActivator(LogicalKeyboardKey.keyL): const SeekByIntent(10),
  const SingleActivator(LogicalKeyboardKey.arrowLeft, shift: true):
      const SeekByIntent(-60),
  const SingleActivator(LogicalKeyboardKey.arrowRight, shift: true):
      const SeekByIntent(60),
  for (var i = 0; i <= 9; i++) ...{
    SingleActivator(_digits[i]): SeekPercentIntent(i),
    SingleActivator(_numpad[i]): SeekPercentIntent(i),
  },
  const SingleActivator(LogicalKeyboardKey.comma): const FrameStepIntent(
    forward: false,
  ),
  const SingleActivator(LogicalKeyboardKey.period): const FrameStepIntent(
    forward: true,
  ),
  const SingleActivator(LogicalKeyboardKey.arrowUp): const VolumeIntent(1),
  const SingleActivator(LogicalKeyboardKey.arrowDown): const VolumeIntent(-1),
  const SingleActivator(LogicalKeyboardKey.keyM): const MuteIntent(),
  const SingleActivator(LogicalKeyboardKey.keyF): const FullscreenIntent(),
  const SingleActivator(LogicalKeyboardKey.escape): const EscapeIntent(),
  const SingleActivator(LogicalKeyboardKey.keyC): const ToggleSubtitlesIntent(),
  const SingleActivator(LogicalKeyboardKey.keyV): const CycleSubtitleIntent(),
  const SingleActivator(LogicalKeyboardKey.keyB): const CycleAudioIntent(),
  const SingleActivator(LogicalKeyboardKey.keyZ): const SubtitleOffsetIntent(
    -0.1,
  ),
  const SingleActivator(LogicalKeyboardKey.keyX): const SubtitleOffsetIntent(
    0.1,
  ),
  const SingleActivator(LogicalKeyboardKey.keyZ, shift: true):
      const SubtitleOffsetIntent(-1),
  const SingleActivator(LogicalKeyboardKey.keyX, shift: true):
      const SubtitleOffsetIntent(1),
  const SingleActivator(LogicalKeyboardKey.bracketLeft): const SpeedStepIntent(
    -1,
  ),
  const SingleActivator(LogicalKeyboardKey.bracketRight): const SpeedStepIntent(
    1,
  ),
  const SingleActivator(LogicalKeyboardKey.backspace): const SpeedResetIntent(),
  const SingleActivator(LogicalKeyboardKey.keyN): const PlaylistIntent(
    next: true,
  ),
  const SingleActivator(LogicalKeyboardKey.keyN, shift: true):
      const PlaylistIntent(next: false),
  const SingleActivator(LogicalKeyboardKey.keyS): const ScreenshotIntent(),
  const SingleActivator(LogicalKeyboardKey.keyP): const MiniPlayerIntent(),
  const SingleActivator(LogicalKeyboardKey.keyG): const SettingsPanelIntent(),
};

const _digits = [
  LogicalKeyboardKey.digit0,
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
  LogicalKeyboardKey.digit7,
  LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9,
];

const _numpad = [
  LogicalKeyboardKey.numpad0,
  LogicalKeyboardKey.numpad1,
  LogicalKeyboardKey.numpad2,
  LogicalKeyboardKey.numpad3,
  LogicalKeyboardKey.numpad4,
  LogicalKeyboardKey.numpad5,
  LogicalKeyboardKey.numpad6,
  LogicalKeyboardKey.numpad7,
  LogicalKeyboardKey.numpad8,
  LogicalKeyboardKey.numpad9,
];

// ------------------------------------------------------------------ widget

/// Wires the video player keys (docs/08) to [PlayerController] and puts a
/// note on screen for each through [onMessage].
///
/// Holds focus for the player, so the keys work as soon as it opens.
class PlayerShortcuts extends ConsumerWidget {
  const PlayerShortcuts({
    required this.child,
    required this.onMessage,
    required this.onToggleFullscreen,
    required this.isFullscreen,
    this.isPanelOpen = false,
    this.onTogglePanel,
<<<<<<< HEAD
    this.isMiniPlayer = false,
    this.onToggleMiniPlayer,
=======
    this.onScreenshot,
>>>>>>> origin/p8/03-video-extras
    super.key,
  });

  final Widget child;
  final ValueChanged<String> onMessage;
  final VoidCallback onToggleFullscreen;
  final bool isFullscreen;

  /// Whether the settings panel is open: Esc closes it first.
  final bool isPanelOpen;

  /// G key: open or close the settings panel.
  final VoidCallback? onTogglePanel;

<<<<<<< HEAD
  /// Whether the mini-player is on: Esc then goes back to the full window.
  final bool isMiniPlayer;

  /// Mini-player on/off (P, and Esc while it is on).
  final VoidCallback? onToggleMiniPlayer;
=======
  /// S key: save a screenshot.
  final VoidCallback? onScreenshot;
>>>>>>> origin/p8/03-video-extras

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final controller = ref.read(playerControllerProvider.notifier);
    PlayerState read() => ref.read(playerControllerProvider);

    void run(Future<void> Function() action) => unawaited(action());

    Action<T> on<T extends Intent>(void Function(T intent) handle) =>
        _PlayerAction<T>(handle);

    void seekBy(int seconds) {
      onMessage(
        seconds >= 0
            ? l10n.osdForward('${seconds.abs()}')
            : l10n.osdBack('${seconds.abs()}'),
      );
    }

    void showVolume() {
      final s = read();
      onMessage(
        s.muted ? l10n.osdMuted : l10n.osdVolume('${s.volume.round()}'),
      );
    }

    String trackName(int id, String? name) =>
        name ?? l10n.osdTrackUnnamed('$id');
    // The same labels as the panel's pages (docs/04 — Track labels).
    String subtitleName(int id, String? name) {
      final track = read().tracks.subtitle.where((t) => t.id == '$id');
      return track.isEmpty
          ? trackName(id, name)
          : subtitleTrackLabel(track.first);
    }

    String audioName(int id, String? name) {
      final track = read().tracks.audio.where((t) => t.id == '$id');
      return track.isEmpty ? trackName(id, name) : audioTrackLabel(track.first);
    }

    final actions = <Type, Action<Intent>>{
      PlayPauseIntent: on<PlayPauseIntent>((_) => run(controller.playOrPause)),
      SeekStepIntent: on<SeekStepIntent>(
        (i) => run(() async {
          final step = await controller.seekStep(i.direction);
          seekBy(step * i.direction.sign);
        }),
      ),
      SeekByIntent: on<SeekByIntent>((i) {
        seekBy(i.seconds);
        run(() => controller.seekRelative(i.seconds));
      }),
      SeekPercentIntent: on<SeekPercentIntent>(
        (i) => run(() async {
          if (!read().isLoaded) return;
          await controller.seekToFraction(i.tenths / 10);
          onMessage(l10n.osdJump(formatPlaybackTime(read().position)));
        }),
      ),
      FrameStepIntent: on<FrameStepIntent>(
        (i) => run(() => controller.frameStep(forward: i.forward)),
      ),
      VolumeIntent: on<VolumeIntent>(
        (i) => run(() async {
          await controller.changeVolume(volumeStep * i.direction);
          showVolume();
        }),
      ),
      MuteIntent: on<MuteIntent>(
        (_) => run(() async {
          await controller.toggleMute();
          showVolume();
        }),
      ),
      FullscreenIntent: on<FullscreenIntent>((_) => onToggleFullscreen()),
      EscapeIntent: on<EscapeIntent>((_) {
        if (isPanelOpen) {
          onTogglePanel?.call();
        } else if (isFullscreen) {
          onToggleFullscreen();
        } else if (isMiniPlayer) {
          onToggleMiniPlayer?.call();
        }
      }),
      ToggleSubtitlesIntent: on<ToggleSubtitlesIntent>((_) {
        controller.toggleSubtitles();
        onMessage(
          read().subtitlesVisible ? l10n.osdSubtitlesOn : l10n.osdSubtitlesOff,
        );
      }),
      CycleSubtitleIntent: on<CycleSubtitleIntent>(
        (_) => run(() async {
          final choice = await controller.cycleSubtitleTrack();
          onMessage(switch (choice) {
            NoSubtitles() => l10n.osdNoSubtitles,
            SubtitlesOff() => l10n.osdSubtitlesOff,
            SubtitleTrackChoice(:final id, :final name) =>
              l10n.osdSubtitleTrack(subtitleName(id, name)),
          });
          if (choice is! NoSubtitles) {
            await ref.read(watchSessionProvider.notifier).rememberSubtitles();
          }
        }),
      ),
      CycleAudioIntent: on<CycleAudioIntent>(
        (_) => run(() async {
          final track = await controller.cycleAudioTrack();
          if (track != null) {
            onMessage(l10n.osdAudioTrack(audioName(track.id, track.name)));
            await ref.read(watchSessionProvider.notifier).rememberAudio();
          }
        }),
      ),
      SubtitleOffsetIntent: on<SubtitleOffsetIntent>(
        (i) => run(() async {
          await controller.nudgeSubtitleDelay(i.seconds);
          onMessage(l10n.osdSubtitleOffset(formatOffset(read().subDelay)));
          await ref.read(watchSessionProvider.notifier).rememberSubtitleDelay();
        }),
      ),
      SpeedStepIntent: on<SpeedStepIntent>(
        (i) => run(() async {
          await controller.stepSpeed(i.direction);
          onMessage(l10n.osdSpeed(formatSpeed(read().speed)));
        }),
      ),
      SpeedResetIntent: on<SpeedResetIntent>(
        (_) => run(() async {
          await controller.resetSpeed();
          onMessage(l10n.osdSpeed(formatSpeed(read().speed)));
        }),
      ),
      PlaylistIntent: on<PlaylistIntent>(
        (i) => run(() async {
          final step = await ref
              .read(folderPlaylistProvider.notifier)
              .step(next: i.next);
          final path = step.path;
          if (step.outcome == FolderStepOutcome.opened && path != null) {
            final name = p.basenameWithoutExtension(path);
            onMessage(
              i.next ? l10n.osdNextVideo(name) : l10n.osdPreviousVideo(name),
            );
          } else if (step.outcome == FolderStepOutcome.none &&
              read().isLoaded) {
            onMessage(i.next ? l10n.osdLastInFolder : l10n.osdFirstInFolder);
          }
        }),
      ),
<<<<<<< HEAD
      // Not wired yet: the key is claimed so it doesn't reach anything
      // else, and does nothing until its phase. Like the others it stands
      // aside while a text box has focus, so S can be typed.
      ScreenshotIntent: on<ScreenshotIntent>((_) {}),
      MiniPlayerIntent: on<MiniPlayerIntent>((_) => onToggleMiniPlayer?.call()),
=======
      ScreenshotIntent: on<ScreenshotIntent>((_) => onScreenshot?.call()),
      // Not wired yet: the key is claimed so it doesn't reach anything
      // else, and does nothing until its phase. Like the others it stands
      // aside while a text box has focus, so P can be typed.
      MiniPlayerIntent: on<MiniPlayerIntent>((_) {}),
>>>>>>> origin/p8/03-video-extras
      SettingsPanelIntent: on<SettingsPanelIntent>(
        (_) => onTogglePanel?.call(),
      ),
    };

    return Shortcuts(
      shortcuts: playerShortcuts,
      child: Actions(
        actions: actions,
        child: _PlayerFocus(panelOpen: isPanelOpen, child: child),
      ),
    );
  }
}

/// A shortcut action that stands aside while a text box has focus, so
/// typing a custom speed in the panel types digits instead of seeking.
class _PlayerAction<T extends Intent> extends CallbackAction<T> {
  _PlayerAction(void Function(T intent) handle)
    : super(onInvoke: (intent) => handle(intent));

  @override
  bool isEnabled(T intent) => !isTyping();
}

/// Whether keyboard focus is in a text box.
bool isTyping() {
  final context = FocusManager.instance.primaryFocus?.context;
  if (context == null) return false;
  return context.widget is EditableText ||
      context.findAncestorWidgetOfExactType<EditableText>() != null;
}

/// Keeps keyboard focus on the player. A control inside the settings panel
/// can take focus; when the panel closes that control goes away, so focus
/// comes back here and the keys keep working.
class _PlayerFocus extends StatefulWidget {
  const _PlayerFocus({required this.panelOpen, required this.child});

  final bool panelOpen;
  final Widget child;

  @override
  State<_PlayerFocus> createState() => _PlayerFocusState();
}

class _PlayerFocusState extends State<_PlayerFocus> {
  final _node = FocusNode(debugLabel: 'player');

  @override
  void didUpdateWidget(_PlayerFocus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.panelOpen && !widget.panelOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _node.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Focus(focusNode: _node, autofocus: true, child: widget.child);
}

/// `+0.3`, `-1.0`, `0.0`: the subtitle offset as the note shows it.
String formatOffset(double seconds) {
  final value = (seconds * 10).round() / 10;
  final text = value.abs().toStringAsFixed(1);
  if (value > 0) return '+$text';
  if (value < 0) return '-$text';
  return text;
}

/// `1.5`, `0.25`, `2`: speed without trailing zeros.
String formatSpeed(double speed) {
  final text = speed.toStringAsFixed(2);
  return text.replaceFirst(RegExp(r'\.?0+$'), '');
}
