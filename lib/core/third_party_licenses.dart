import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bundled notices file (docs/09 · Licensing).
const thirdPartyNoticesAsset = 'THIRD_PARTY_NOTICES.md';

/// Inter's license text.
const interLicenseAsset = 'assets/fonts/OFL.txt';

/// Splits THIRD_PARTY_NOTICES.md into one license per `## ` section: the
/// heading names it, the lines under it are its text. Lines before the
/// first heading are the file's own introduction and are left out.
List<LicenseEntry> parseThirdPartyNotices(String text, {String? interText}) {
  final entries = <LicenseEntry>[];
  String? name;
  final body = StringBuffer();
  void flush() {
    if (name == null) return;
    var paragraphs = body.toString().trim();
    if (name == 'Inter' && interText != null) {
      paragraphs = '$paragraphs\n\n${interText.trim()}';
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
    final inter = await assets.loadString(interLicenseAsset);
    yield* Stream.fromIterable(
      parseThirdPartyNotices(notices, interText: inter),
    );
  });
}
