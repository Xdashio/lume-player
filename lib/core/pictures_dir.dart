import 'dart:io';

import 'package:path/path.dart' as p;

/// The user's Pictures folder: on Linux the `XDG_PICTURES_DIR` from
/// `~/.config/user-dirs.dirs` (it is renamed in other languages), else
/// `~/Pictures`; on Windows and macOS `<home>/Pictures`.
///
/// [environment], [userDirs] and [isWindows] are for tests.
String picturesDirectory({
  Map<String, String>? environment,
  String? userDirs,
  bool? isWindows,
}) {
  final env = environment ?? Platform.environment;
  final windows = isWindows ?? Platform.isWindows;
  final context = windows ? p.windows : p.posix;
  final home = (windows ? env['USERPROFILE'] : env['HOME']) ?? '';
  if (!windows) {
    final fromEnv = env['XDG_PICTURES_DIR'];
    if (fromEnv != null && fromEnv.isNotEmpty) {
      return _expandHome(fromEnv, home);
    }
    final text = userDirs ?? _readUserDirs(env, home);
    final match = RegExp(
      r'^\s*XDG_PICTURES_DIR\s*=\s*"?([^"\n]*)"?',
      multiLine: true,
    ).firstMatch(text ?? '');
    final value = match?[1]?.trim();
    // `$HOME/` alone means "no Pictures folder"; use the usual one then.
    if (value != null && value.isNotEmpty) {
      final dir = _expandHome(value, home);
      if (p.posix.normalize(dir) != p.posix.normalize(home)) return dir;
    }
  }
  return context.join(home, 'Pictures');
}

String? _readUserDirs(Map<String, String> env, String home) {
  final config = env['XDG_CONFIG_HOME'];
  final base = config != null && config.isNotEmpty
      ? config
      : p.posix.join(home, '.config');
  final file = File(p.posix.join(base, 'user-dirs.dirs'));
  try {
    return file.existsSync() ? file.readAsStringSync() : null;
  } on FileSystemException {
    return null;
  }
}

String _expandHome(String path, String home) => path
    .replaceFirst(RegExp(r'^\$HOME(?=/|$)'), home)
    .replaceFirst(RegExp(r'^~(?=/|$)'), home);
