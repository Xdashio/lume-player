/// Formats a playback time for the control bar and seek bubble (docs/06).
///
/// `m:ss` under an hour, `h:mm:ss` from an hour up, e.g. `20:32`, `2:36:31`.
/// Negative durations show as `0:00`.
String formatPlaybackTime(Duration time) {
  final total = time.isNegative ? 0 : time.inSeconds;
  final hours = total ~/ 3600;
  final minutes = (total % 3600) ~/ 60;
  final seconds = total % 60;
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    final mm = minutes.toString().padLeft(2, '0');
    return '$hours:$mm:$ss';
  }
  return '$minutes:$ss';
}

/// `position / duration`, as shown next to the volume button.
String formatPlaybackProgress(Duration position, Duration duration) =>
    '${formatPlaybackTime(position)} / ${formatPlaybackTime(duration)}';
