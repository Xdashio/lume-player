/// Languages Settings offers for preferred subtitle and audio tracks
/// (P8-02): a two-letter code (ISO 639-1) and the three-letter codes
/// (ISO 639-2/B and /T) that files use for the same language.
const pickableLanguages = <String, List<String>>{
  'en': ['eng'],
  'es': ['spa'],
  'fr': ['fre', 'fra'],
  'de': ['ger', 'deu'],
  'it': ['ita'],
  'pt': ['por'],
  'ru': ['rus'],
  'zh': ['chi', 'zho'],
  'ja': ['jpn'],
  'ko': ['kor'],
  'ar': ['ara'],
  'hi': ['hin'],
  'sw': ['swa'],
  'nl': ['dut', 'nld'],
  'sv': ['swe'],
  'no': ['nor'],
  'da': ['dan'],
  'fi': ['fin'],
  'pl': ['pol'],
  'tr': ['tur'],
  'el': ['gre', 'ell'],
  'he': ['heb'],
  'th': ['tha'],
  'vi': ['vie'],
  'id': ['ind'],
  'uk': ['ukr'],
  'cs': ['cze', 'ces'],
  'hu': ['hun'],
  'ro': ['rum', 'ron'],
};

/// The `slang` / `alang` value for mpv: each saved code followed by its
/// three-letter forms, so a track tagged `eng` matches a saved `en`.
String mpvLanguageList(List<String> codes) => [
  for (final code in codes) ...[code, ...?pickableLanguages[code]],
].join(',');
