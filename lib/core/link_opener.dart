import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Lume's page on GitHub (Settings → About).
const lumeSourceUrl = 'https://github.com/Xdashio/lume-player';

/// Where new versions are published.
const lumeReleasesUrl = '$lumeSourceUrl/releases';

/// Opens a web page in the default browser.
// ignore: one_member_abstracts
abstract interface class LinkOpener {
  /// Opens [url]; false when the system couldn't.
  Future<bool> open(String url);
}

/// Uses `explorer` on Windows, `open` on macOS and `xdg-open` elsewhere.
class SystemLinkOpener implements LinkOpener {
  const SystemLinkOpener();

  @override
  Future<bool> open(String url) async {
    try {
      final ProcessResult result;
      if (Platform.isWindows) {
        // Explorer exits with 1 even when it worked.
        await Process.run('explorer', [url]);
        return true;
      } else if (Platform.isMacOS) {
        result = await Process.run('open', [url]);
      } else {
        result = await Process.run('xdg-open', [url]);
      }
      return result.exitCode == 0;
    } on Object {
      return false;
    }
  }
}

/// Overridden in tests with a fake.
final linkOpenerProvider = Provider<LinkOpener>(
  (ref) => const SystemLinkOpener(),
);
