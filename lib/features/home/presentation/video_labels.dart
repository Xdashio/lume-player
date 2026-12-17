import 'package:intl/intl.dart';
import 'package:lume/core/filename_parser.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// What the file name says beside the title (V-01): "S1 E4" for an
/// episode, the year for a film, or null when it says neither.
String? videoDetail(AppLocalizations l10n, ParsedName name) {
  final episode = name.episode;
  if (episode != null) {
    final season = name.season;
    return season == null
        ? l10n.videoEpisodeOnly(episode)
        : l10n.videoEpisode(season, episode);
  }
  return name.year?.toString();
}

/// How much of [video] is left, like "42 min left" (D-11: state, not a
/// label). Null when Lume doesn't know its length.
String? timeLeft(AppLocalizations l10n, RecentVideo video) {
  if (video.duration <= Duration.zero) return null;
  final left = video.duration - video.position;
  if (left <= Duration.zero) return null;
  final minutes = (left.inSeconds / 60).ceil();
  if (minutes < 60) return l10n.recentMinutesLeft(minutes);
  return l10n.recentHoursLeft(minutes ~/ 60, minutes % 60);
}

/// The time of day in the user's clock, like "00:12" or "12:12 AM".
String clockTime(BuildContext context, DateTime when) =>
    MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(when),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );

/// When a video was last watched, as short as it can be said (V-03):
/// "Today, 00:12", "Yesterday", "Mon" within the week, "Dec 12" this
/// year, else "Dec 12, 2025".
String lastWatchedLabel(BuildContext context, DateTime when, {DateTime? now}) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  final today = _day(now ?? DateTime.now());
  final day = _day(when);
  final days = (today.difference(day).inHours / 24).round();
  if (days <= 0) return l10n.videoToday(clockTime(context, when));
  if (days == 1) return l10n.videoYesterday;
  if (days < 7) return DateFormat.E(locale).format(when);
  if (when.year == today.year) return DateFormat.MMMd(locale).format(when);
  return DateFormat.yMMMd(locale).format(when);
}

DateTime _day(DateTime t) => DateTime(t.year, t.month, t.day);

/// How long a video is, like "2 h 4 min" or "42 min" (V-04); null when
/// Lume doesn't know yet.
String? videoLength(AppLocalizations l10n, Duration duration) {
  if (duration <= Duration.zero) return null;
  final minutes = (duration.inSeconds / 60).round();
  if (minutes < 60) return l10n.videoLengthMinutes(minutes);
  return l10n.videoLengthHours(minutes ~/ 60, minutes % 60);
}

/// A file size like "1.4 GB" or "700 MB" (V-05); null when unknown.
String? videoSize(AppLocalizations l10n, int bytes) {
  if (bytes <= 0) return null;
  const mb = 1024 * 1024;
  const gb = 1024 * mb;
  if (bytes >= gb) {
    return l10n.videoSizeGigabytes((bytes / gb).toStringAsFixed(1));
  }
  return l10n.videoSizeMegabytes((bytes / mb).ceil().toString());
}

/// How much was watched, in words: "58%", "Watched" or "Not started".
String videoProgress(AppLocalizations l10n, RecentVideo video) {
  if (video.completed) return l10n.historyWatched;
  if (video.position <= Duration.zero || video.duration <= Duration.zero) {
    return l10n.historyNotStarted;
  }
  return '${(video.progress * 100).round()}%';
}

/// When a History row was played (V-04): the time today and yesterday
/// (the group says the day), "Mon 22:14" within the week, else the date.
String historyTime(BuildContext context, DateTime when, {DateTime? now}) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final today = _day(now ?? DateTime.now());
  final days = (today.difference(_day(when)).inHours / 24).round();
  if (days <= 1) return clockTime(context, when);
  if (days < 7) {
    return '${DateFormat.E(locale).format(when)} ${clockTime(context, when)}';
  }
  if (when.year == today.year) return DateFormat.MMMd(locale).format(when);
  return DateFormat.yMMMd(locale).format(when);
}
