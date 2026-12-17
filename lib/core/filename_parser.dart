import 'package:lume/core/media_files.dart';
import 'package:meta/meta.dart';

/// What a video's file name says about it (P4-02), used for the
/// OpenSubtitles query search when the file hash finds nothing.
@immutable
class ParsedName {
  const ParsedName({required this.title, this.year, this.season, this.episode});

  final String title;
  final int? year;
  final int? season;
  final int? episode;

  @override
  bool operator ==(Object other) =>
      other is ParsedName &&
      other.title == title &&
      other.year == year &&
      other.season == season &&
      other.episode == episode;

  @override
  int get hashCode => Object.hash(title, year, season, episode);

  @override
  String toString() =>
      'ParsedName($title, year: $year, season: $season, episode: $episode)';
}

// Episode markers, tried in this order. Each gives season and episode
// groups (season may be absent for anime-style "Title - 05").
final _episodePatterns = [
  // S02E05, s2e5, S02.E05, S02 E05, S01E01E02 (first episode wins).
  RegExp(r'\bs(\d{1,2})[ ._-]?e(\d{1,3})', caseSensitive: false),
  // 2x05, 02x05 (not a resolution such as 1920x1080).
  RegExp(r'(?<!\d)(\d{1,2})x(\d{2,3})(?!\d)', caseSensitive: false),
  // Season 2 Episode 10.
  RegExp(
    r'\bseason ?(\d{1,2})[ ._-]*episode ?(\d{1,3})\b',
    caseSensitive: false,
  ),
];

// "Title - 05": an episode number on its own after a dash.
final _dashEpisode = RegExp(r' - (\d{1,3})(?:v\d)?(?= |$)');

final _year = RegExp(r'(?<![\d])((?:19|20)\d{2})(?![\d])');

// Release tags: everything from the first of these on is not the title.
final _junk = RegExp(
  r'\b('
  r'\d{3,4}p|4k|uhd|hdr\d*|10bit|8bit|'
  'blu-?ray|bdrip|brrip|web-?dl|web-?rip|web|hdtv|dvdrip|dvd|hdrip|remux|'
  'x26[45]|h ?26[45]|hevc|avc|av1|xvid|divx|'
  r'aac\d?|ac3|dts|ddp?\d?|truehd|atmos|'
  'proper|repack|remastered|imax|extended|unrated|limited|internal|'
  'multi|subbed|dubbed'
  r')\b',
  caseSensitive: false,
);

/// Reads title, year, season and episode from a file name or path.
///
/// Handles `Movie.Name.2024.1080p`, `Show.S02E05`, `show 2x05`,
/// `Season 2 Episode 10`, `[Group] Show - 05`, a year in brackets and
/// titles that are themselves numbers (`1917.2019`).
ParsedName parseFileName(String pathOrName) {
  var name = pathOrName.split(RegExp(r'[\\/]')).last;
  final dot = name.lastIndexOf('.');
  if (dot > 0) {
    final ext = name.substring(dot + 1).toLowerCase();
    if (videoExtensions.contains(ext) || subtitleExtensions.contains(ext)) {
      name = name.substring(0, dot);
    }
  }

  // Leading "[Group] " and bracket tags like "[1080p]"; brackets around a
  // year keep the year.
  var text = name
      .replaceFirst(RegExp(r'^\s*\[[^\]]*\]\s*'), '')
      .replaceAllMapped(
        RegExp(r'[\[(]([^\])]*)[\])]'),
        (m) => _year.hasMatch(m[1]!) && m[1]!.trim().length == 4
            ? ' ${m[1]} '
            : ' ',
      )
      .replaceAll(RegExp('[._]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (text.isEmpty) text = name.trim();

  int? season;
  int? episode;
  var cut = text.length;

  for (final pattern in _episodePatterns) {
    final m = pattern.firstMatch(text);
    if (m != null) {
      season = int.parse(m[1]!);
      episode = int.parse(m[2]!);
      cut = m.start;
      break;
    }
  }
  if (episode == null) {
    final m = _dashEpisode.firstMatch(text);
    if (m != null && m.start > 0) {
      episode = int.parse(m[1]!);
      cut = m.start;
    }
  }

  final junk = _junk.firstMatch(text);
  if (junk != null && junk.start > 0 && junk.start < cut) cut = junk.start;

  // The year is the last year-like number before the cut that isn't the
  // whole title, so "1917 2019" is 1917 from 2019 and "Blade Runner 2049
  // 2017" keeps 2049 in the title.
  int? year;
  final head = text.substring(0, cut);
  final years = _year.allMatches(head).where((m) => m.start > 0).toList();
  if (years.isNotEmpty) {
    final m = years.last;
    year = int.parse(m[1]!);
    cut = m.start;
  }

  var title = text
      .substring(0, cut)
      .replaceAll(RegExp(r'[\s\-–]+$'), '')
      .trim();
  if (title.isEmpty) title = text;
  return ParsedName(title: title, year: year, season: season, episode: episode);
}
