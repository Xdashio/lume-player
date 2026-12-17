import 'dart:async';
import 'dart:ui' show AppExitResponse;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/video_player/application/audio_output_watcher.dart';
import 'package:lume/features/video_player/application/subtitle_style.dart';
import 'package:lume/features/video_player/application/subtitle_sync.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show formatOffset;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/sync_service.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps the watch history running for the whole app (docs/04 — Resume
/// logic): asks "Resume from 1:02:13?" with [Resume] [Start over] when a
/// video opens partway watched, and saves the position when the app
/// closes.
///
/// When the toast goes away by itself, the video resumes (docs/07 —
/// Open & resume).
class WatchSessionScope extends ConsumerStatefulWidget {
  /// Wraps [child], the routed app.
  const WatchSessionScope({required this.child, super.key});

  /// The routed app.
  final Widget child;

  @override
  ConsumerState<WatchSessionScope> createState() => _WatchSessionScopeState();
}

class _WatchSessionScopeState extends ConsumerState<WatchSessionScope> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onExitRequested: _onExitRequested);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<AppExitResponse> _onExitRequested() async {
    await ref.read(watchSessionProvider.notifier).flush();
    // A style change still waiting to be written (P3-04).
    await ref.read(subtitleStyleControllerProvider.notifier).save();
    return AppExitResponse.exit;
  }

  Future<void> _ask(ResumeOffer offer) async {
    final l10n = AppLocalizations.of(context);
    final session = ref.read(watchSessionProvider.notifier);
    final closed = await showToast(
      context,
      l10n.resumePrompt(formatPlaybackTime(offer.position)),
      actions: [
        (
          label: l10n.resumeAction,
          onPressed: () => unawaited(session.resume()),
        ),
        (label: l10n.resumeStartOver, onPressed: session.startOver),
      ],
    );
    // Gone by itself: resume, unless the offer has since changed.
    if (closed != SnackBarClosedReason.action &&
        mounted &&
        ref.read(watchSessionProvider) == offer) {
      await session.resume();
    }
  }

  /// Toast for a finished sync (docs/05 — SyncService flow, step 4 and 6).
  void _reportSync(SyncReport report) {
    final l10n = AppLocalizations.of(context);
    final outcome = report.outcome;
    if (outcome != null) {
      final shift = outcome.shift;
      unawaited(
        showToast(
          context,
          shift == null
              ? l10n.syncDone
              : l10n.syncShifted(formatOffset(shift.inMilliseconds / 1000)),
        ),
      );
      return;
    }
    final sync = ref.read(subtitleSyncProvider.notifier);
    final message = switch (report.error?.code) {
      LumeErrorCode.unsupportedFormat => l10n.syncImageSubtitles,
      LumeErrorCode.noSubtitleSelected => l10n.syncNoSubtitle,
      LumeErrorCode.toolMissing => l10n.syncToolsMissing,
      _ => null,
    };
    if (message != null) {
      unawaited(showToast(context, message));
      return;
    }
    unawaited(
      showToast(
        context,
        report.error?.cause is SyncNoMatch ? l10n.syncNoMatch : l10n.syncFailed,
        actions: [
          if (report.mode == SyncMode.quick)
            (
              label: l10n.syncTryDeep,
              onPressed: () => unawaited(sync.start(SyncMode.deep)),
            ),
          // The offset buttons are on the Sync page the sync started from.
          (label: l10n.syncAdjustManually, onPressed: () {}),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the audio output (and its saved delay) current (P2-05b).
    ref
      ..watch(audioOutputWatcherProvider)
      ..listen<ResumeOffer?>(watchSessionProvider, (previous, offer) {
        if (offer != null && offer != previous) unawaited(_ask(offer));
      })
      ..listen<SyncReport?>(subtitleSyncProvider.select((s) => s.report), (
        previous,
        report,
      ) {
        if (report != null && !identical(report, previous)) {
          _reportSync(report);
        }
      });
    return widget.child;
  }
}
