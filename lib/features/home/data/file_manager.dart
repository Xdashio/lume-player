import 'dart:io';

import 'package:lume/core/media_files.dart';
import 'package:path/path.dart' as p;

/// Shows a file in the system file manager (Home → Show in folder).
// ignore: one_member_abstracts
abstract interface class FileManager {
  /// Opens the folder holding [path], with the file selected where the
  /// platform can. False when it couldn't.
  Future<bool> reveal(String path);
}

/// Uses Explorer on Windows, Finder on macOS and `xdg-open` elsewhere.
class SystemFileManager implements FileManager {
  /// Creates the system file manager.
  const SystemFileManager();

  @override
  Future<bool> reveal(String path) async {
    // Paths saved before the fix may still use `/` on Windows, which
    // Explorer's /select ignores.
    final native = localPath(path);
    try {
      final ProcessResult result;
      if (Platform.isWindows) {
        // Explorer exits with 1 even when it worked.
        await Process.run('explorer', ['/select,', native]);
        return true;
      } else if (Platform.isMacOS) {
        result = await Process.run('open', ['-R', native]);
      } else {
        result = await Process.run('xdg-open', [p.dirname(native)]);
      }
      return result.exitCode == 0;
    } on ProcessException {
      return false;
    }
  }
}
