import 'package:lume/core/media_files.dart' show subtitleExtensions;
import 'package:media_kit/media_kit.dart' show AudioTrack, SubtitleTrack;

/// Track labels (docs/04 — Track labels).
///
/// Audio: `English 7.1` · `Japanese 2.0 (Commentary)` · fallback `Track 2`.
/// Subtitles: `English` · `English (SDH)` · `English — external` ·
/// `[PGS] English`.
String audioTrackLabel(AudioTrack track) {
  final language = languageName(track.language);
  final title = _clean(track.title);
  final layout = channelLayout(track.channels, track.channelscount);
  final base = language ?? title ?? 'Track ${track.id}';
  final parts = [base, ?layout];
  final extra = language != null && title != null && !_same(title, language)
      ? ' ($title)'
      : '';
  return '${parts.join(' ')}$extra';
}

/// Label for a subtitle track; see [audioTrackLabel].
String subtitleTrackLabel(SubtitleTrack track) {
  final language = _subtitleLanguage(track);
  final title = _clean(track.title);
  final external = track.uri || track.data || isSubtitleFileName(track.title);
  final format = _imageFormat(track.codec);

  var label = language ?? title ?? 'Track ${track.id}';
  if (language != null && title != null && !_same(title, language)) {
    // A file name as title (external subtitles) says nothing new.
    if (!external) label = '$label ($title)';
  }
  if (format != null) label = '[$format] $label';
  if (external) label = '$label — external';
  return label;
}

/// Whether [title] is a subtitle file name, as mpv titles a sidecar it
/// loaded itself (`movie.fr.srt`); media_kit doesn't pass mpv's `external`.
bool isSubtitleFileName(String? title) {
  final name = title?.trim().toLowerCase();
  if (name == null) return false;
  return subtitleExtensions.any((ext) => name.endsWith('.$ext'));
}

/// The track's language, or for a file loaded by hand (mpv gives no
/// language then) the code in its name: `talk.en.srt` → English.
String? _subtitleLanguage(SubtitleTrack track) =>
    languageName(track.language) ?? languageFromFileName(track.title);

/// Language named by a known code in a subtitle file name, looking from
/// the end: `movie.pt.forced.srt` → Portuguese. Null when none is known.
String? languageFromFileName(String? name) {
  if (!isSubtitleFileName(name)) return null;
  final parts = name!.trim().toLowerCase().split('.');
  for (final part in parts.sublist(1, parts.length - 1).reversed) {
    final language = _languages[part];
    if (language != null) return language;
  }
  return null;
}

/// Short audio label for a panel tile: `English 7.1`, without the title.
/// Without a language the layout is set apart (`Track 1 · 1.0`), so it
/// doesn't run into the number (UX-04).
String audioTrackShortLabel(AudioTrack track) {
  final language = languageName(track.language);
  final name = language ?? _shorten(_clean(track.title)) ?? 'Track ${track.id}';
  final layout = channelLayout(track.channels, track.channelscount);
  return [name, ?layout].join(language == null ? ' · ' : ' ');
}

/// Short subtitle label for a panel tile: just the language (`English`).
/// A file with no language in its name reads `From file`, not a cut-off
/// file name (UX-04).
String subtitleTrackShortLabel(SubtitleTrack track) =>
    _subtitleLanguage(track) ??
    (isSubtitleFileName(track.title) ? 'From file' : null) ??
    _shorten(_clean(track.title)) ??
    'Track ${track.id}';

String? _shorten(String? value) {
  if (value == null || value.length <= 14) return value;
  return '${value.substring(0, 13).trimRight()}…';
}

/// `5.1`, `7.1`, `2.0`… from mpv's `demux-channels` or, when that reads
/// `unknown6`, from the channel count (docs/04).
String? channelLayout(String? channels, int? count) {
  final named = channels?.trim().toLowerCase();
  if (named != null && named.isNotEmpty && !named.startsWith('unknown')) {
    final match = RegExp(r'^\d+\.\d').firstMatch(named);
    if (match != null) return match.group(0);
    if (named == 'stereo') return '2.0';
    if (named == 'mono') return '1.0';
  }
  final n = count ?? int.tryParse(named?.replaceFirst('unknown', '') ?? '');
  return switch (n) {
    null || <= 0 => null,
    1 => '1.0',
    2 => '2.0',
    3 => '2.1',
    6 => '5.1',
    8 => '7.1',
    _ => '$n ch',
  };
}

/// Name for an OpenSubtitles language code (`en`, `pt-BR`, `zh-CN`).
String onlineLanguageName(String code) {
  final lower = code.trim().toLowerCase();
  final special = _onlineLanguages[lower];
  if (special != null) return special;
  return languageName(lower.split('-').first) ?? code;
}

const _onlineLanguages = {
  'pt-br': 'Portuguese (Brazil)',
  'pt-pt': 'Portuguese',
  'zh-cn': 'Chinese (simplified)',
  'zh-tw': 'Chinese (traditional)',
  'ze': 'Chinese bilingual',
  'ea': 'Spanish (Latin America)',
};

/// English name for an ISO 639 code (`eng`, `en`), or the code in capitals
/// when unknown. Null for missing or undetermined (`und`).
String? languageName(String? code) {
  final value = _clean(code)?.toLowerCase();
  if (value == null || value == 'und' || value == 'zxx') return null;
  final name = _languages[value];
  if (name != null) return name;
  // Already a name ("English") or a code we don't know.
  return value.length <= 3 ? value.toUpperCase() : _clean(code);
}

String? _imageFormat(String? codec) => switch (codec?.toLowerCase()) {
  'hdmv_pgs_subtitle' || 'pgs' => 'PGS',
  'dvd_subtitle' || 'dvdsub' => 'VobSub',
  'dvb_subtitle' => 'DVB',
  _ => null,
};

String? _clean(String? value) {
  final trimmed = value?.trim();
  return trimmed == null || trimmed.isEmpty ? null : trimmed;
}

bool _same(String a, String b) => a.toLowerCase() == b.toLowerCase();

const _languages = {
  'en': 'English',
  'eng': 'English',
  'ja': 'Japanese',
  'jpn': 'Japanese',
  'es': 'Spanish',
  'spa': 'Spanish',
  'fr': 'French',
  'fre': 'French',
  'fra': 'French',
  'de': 'German',
  'ger': 'German',
  'deu': 'German',
  'it': 'Italian',
  'ita': 'Italian',
  'pt': 'Portuguese',
  'por': 'Portuguese',
  'ru': 'Russian',
  'rus': 'Russian',
  'zh': 'Chinese',
  'chi': 'Chinese',
  'zho': 'Chinese',
  'ko': 'Korean',
  'kor': 'Korean',
  'ar': 'Arabic',
  'ara': 'Arabic',
  'hi': 'Hindi',
  'hin': 'Hindi',
  'sw': 'Swahili',
  'swa': 'Swahili',
  'nl': 'Dutch',
  'dut': 'Dutch',
  'nld': 'Dutch',
  'sv': 'Swedish',
  'swe': 'Swedish',
  'no': 'Norwegian',
  'nor': 'Norwegian',
  'da': 'Danish',
  'dan': 'Danish',
  'fi': 'Finnish',
  'fin': 'Finnish',
  'pl': 'Polish',
  'pol': 'Polish',
  'tr': 'Turkish',
  'tur': 'Turkish',
  'el': 'Greek',
  'gre': 'Greek',
  'ell': 'Greek',
  'he': 'Hebrew',
  'heb': 'Hebrew',
  'th': 'Thai',
  'tha': 'Thai',
  'vi': 'Vietnamese',
  'vie': 'Vietnamese',
  'id': 'Indonesian',
  'ind': 'Indonesian',
  'uk': 'Ukrainian',
  'ukr': 'Ukrainian',
  'cs': 'Czech',
  'cze': 'Czech',
  'ces': 'Czech',
  'hu': 'Hungarian',
  'hun': 'Hungarian',
  'ro': 'Romanian',
  'rum': 'Romanian',
  'ron': 'Romanian',
};
