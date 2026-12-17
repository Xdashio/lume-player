import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bundled notices file (docs/09 · Licensing).
const thirdPartyNoticesAsset = 'THIRD_PARTY_NOTICES.md';

/// The UI font's license text (Plus Jakarta Sans, OFL-1.1).
const fontLicenseAsset = 'assets/fonts/OFL.txt';

/// The notices section the font's license text is added to.
const fontNoticeName = 'Plus Jakarta Sans';

/// Splits THIRD_PARTY_NOTICES.md into one license per `## ` section: the
/// heading names it, the lines under it are its text. Lines before the
/// first heading are the file's own introduction and are left out.
List<LicenseEntry> parseThirdPartyNotices(String text, {String? fontText}) {
  final entries = <LicenseEntry>[];
  String? name;
  final body = StringBuffer();
  void flush() {
    if (name == null) return;
    var paragraphs = body.toString().trim();
    if (name == fontNoticeName && fontText != null) {
      paragraphs = '$paragraphs\n\n${fontText.trim()}';
    }
    entries.add(LicenseEntryWithLineBreaks([name], paragraphs));
    body.clear();
  }

  for (final line in text.split('\n')) {
    if (line.startsWith('## ')) {
      flush();
      name = line.substring(3).trim();
    } else if (name != null) {
      body.writeln(_plain(line));
    }
  }
  flush();
  return entries;
}

/// A Markdown line as the license page wants it: each `- ` item its own
/// paragraph, an item's wrapped lines joined to it, no backticks.
String _plain(String line) {
  final text = line.replaceAll('`', '');
  if (text.startsWith('- ')) return '\n${text.substring(2)}';
  return text.trimLeft();
}

/// Adds the bundled programs and fonts to Flutter's license list, so the
/// Licenses page in Settings → About shows them with the Dart packages.
void registerThirdPartyLicenses([AssetBundle? bundle]) {
  final assets = bundle ?? rootBundle;
  LicenseRegistry.addLicense(() async* {
    final notices = await assets.loadString(thirdPartyNoticesAsset);
    final inter = await assets.loadString(fontLicenseAsset);
    yield* Stream.fromIterable(
      parseThirdPartyNotices(notices, fontText: inter),
    );
  });
}
