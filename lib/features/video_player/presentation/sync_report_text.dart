import 'package:lume/core/errors.dart';
import 'package:lume/features/video_player/application/subtitle_sync.dart';
import 'package:lume/features/video_player/presentation/widgets/player_shortcuts.dart'
    show formatOffset;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/sync_service.dart';

/// What a finished sync says, in the toast and on the Sync page.
String syncReportText(AppLocalizations l10n, SyncReport report) {
  final outcome = report.outcome;
  if (outcome != null) {
    // A stretched file moves each line by a different amount: the first
    // line's shift would say little.
    if (outcome.stretched) return l10n.syncStretched;
    final shift = outcome.shift;
    return shift == null
        ? l10n.syncDone
        : l10n.syncShifted(formatOffset(shift.inMilliseconds / 1000));
  }
  return switch (report.error?.code) {
    LumeErrorCode.unsupportedFormat => l10n.syncImageSubtitles,
    LumeErrorCode.noSubtitleSelected => l10n.syncNoSubtitle,
    LumeErrorCode.toolMissing => l10n.syncToolsMissing,
    _ =>
      report.error?.cause is SyncNoMatch ? l10n.syncNoMatch : l10n.syncFailed,
  };
}

/// Whether a failed sync's toast offers Try Deep sync and Adjust manually.
bool syncReportOffersRetry(SyncReport report) =>
    !report.succeeded &&
    switch (report.error?.code) {
      LumeErrorCode.unsupportedFormat ||
      LumeErrorCode.noSubtitleSelected ||
      LumeErrorCode.toolMissing => false,
      _ => true,
    };
