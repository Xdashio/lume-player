// Downloads the pinned tools Lume bundles for subtitle sync (alass-cli,
// ffmpeg, ffprobe), checks their SHA-256 and puts them in the build's
// tools/ folder next to the app's executable (docs/09 — Bundled tools,
// ADR 0003). ToolLocator (lib/services/tool_locator.dart) finds them there.
//
// Run after `flutter build <os>`:
//
//   dart run tools/fetch_tools.dart                  # this OS, release build
//   dart run tools/fetch_tools.dart --mode debug     # next to `flutter run`
//   dart run tools/fetch_tools.dart --target windows-x64 --out some/dir
//
// Downloads are kept in build/tools-cache/ and reused while their checksum
// still matches. A checksum that doesn't match stops the script and nothing
// is placed.

import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// alass release used everywhere (https://github.com/kaegi/alass).
const alassVersion = '2.0.0';

/// ffmpeg and ffprobe version of the pinned static builds.
const ffmpegVersion = '6.1.1';

const _alassRelease =
    'https://github.com/kaegi/alass/releases/download/v$alassVersion';

// Static builds republished as GitHub release assets by the ffmpeg-static
// project, tag b6.1.1. They are GPL-3.0 builds (--enable-gpl
// --enable-version3); docs/09 explains why no LGPL build is pinned yet.
const _ffmpegRelease =
    'https://github.com/eugeneware/ffmpeg-static/releases/download/b$ffmpegVersion';

/// How a downloaded file becomes the tool.
enum Unpack {
  /// The download is the executable.
  none,

  /// The download is the gzip-compressed executable.
  gzip,

  /// The executable is one entry ([ToolAsset.member]) of a zip.
  zip,
}

/// One pinned download that yields one tool.
@immutable
class ToolAsset {
  const ToolAsset({
    required this.tool,
    required this.version,
    required this.license,
    required this.url,
    required this.sha256,
    this.unpack = Unpack.none,
    this.member,
  });

  /// Bundled file name without `.exe`: alass-cli, ffmpeg or ffprobe.
  final String tool;
  final String version;
  final String license;
  final String url;

  /// SHA-256 of the downloaded file, lower-case hex.
  final String sha256;
  final Unpack unpack;

  /// Path inside the zip for [Unpack.zip].
  final String? member;

  /// Name the download is cached under.
  String get cacheName => '${sha256.substring(0, 12)}-${p.url.basename(url)}';
}

/// A tool with no pinned binary for a target: built from source with cargo
/// (alass on macOS and Linux arm64, docs/09).
@immutable
class SourceBuild {
  const SourceBuild({
    required this.tool,
    required this.crate,
    required this.version,
    required this.license,
  });

  final String tool;
  final String crate;
  final String version;
  final String license;

  /// cargo arguments that install the pinned crate under [root].
  List<String> cargoArgs(String root) => [
    'install',
    crate,
    '--version',
    version,
    '--locked',
    '--root',
    root,
  ];
}

/// What a target needs: pinned downloads plus tools built from source.
@immutable
class TargetTools {
  const TargetTools({
    required this.os,
    required this.assets,
    this.builds = const [],
  });

  /// linux, windows or macos.
  final String os;
  final List<ToolAsset> assets;
  final List<SourceBuild> builds;

  bool get isWindows => os == 'windows';
}

const _alassFromSource = SourceBuild(
  tool: 'alass-cli',
  crate: 'alass-cli',
  version: alassVersion,
  license: 'GPL-3.0',
);

ToolAsset _ffmpeg(String tool, String platform, String sha256) => ToolAsset(
  tool: tool,
  version: ffmpegVersion,
  license: 'GPL-3.0',
  url: '$_ffmpegRelease/$tool-$platform.gz',
  sha256: sha256,
  unpack: Unpack.gzip,
);

/// Pinned tools per target (`<os>-<arch>`). Update the versions and every
/// checksum together, and the table in docs/09.
final Map<String, TargetTools> manifest = {
  'linux-x64': TargetTools(
    os: 'linux',
    assets: [
      const ToolAsset(
        tool: 'alass-cli',
        version: alassVersion,
        license: 'GPL-3.0',
        url: '$_alassRelease/alass-linux64',
        sha256:
            '7bd0b9ae7e035d3ba940eacffb21243614df36231d47f21f0b4ce42001ab7fcd',
      ),
      _ffmpeg(
        'ffmpeg',
        'linux-x64',
        'bfe8a8fc511530457b528c48d77b5737527b504a3797a9bc4866aeca69c2dffa',
      ),
      _ffmpeg(
        'ffprobe',
        'linux-x64',
        '25d9b6ccb05e3d9de9e04e31e2506d8dd7f9f0418981965ac6df12e8d3afd067',
      ),
    ],
  ),
  'linux-arm64': TargetTools(
    os: 'linux',
    assets: [
      _ffmpeg(
        'ffmpeg',
        'linux-arm64',
        '754a678672298bc68156adff58aa7385a592c2b30b1d0ae8750c45c915c4bac0',
      ),
      _ffmpeg(
        'ffprobe',
        'linux-arm64',
        '2ab6aba60ee84412dff9188720703376cb4e7aaf7e0b5e43aa8249f2acae5bf8',
      ),
    ],
    builds: const [_alassFromSource],
  ),
  'windows-x64': TargetTools(
    os: 'windows',
    assets: [
      const ToolAsset(
        tool: 'alass-cli',
        version: alassVersion,
        license: 'GPL-3.0',
        url: '$_alassRelease/alass-windows64.zip',
        sha256:
            'e81a72f97f592910e909a2352d6b8c0de0801c51ac1383bad4ebf3f2ecdd2fd8',
        unpack: Unpack.zip,
        member: 'alass-windows64/bin/alass-cli.exe',
      ),
      _ffmpeg(
        'ffmpeg',
        'win32-x64',
        '8883a3dffbd0a16cf4ef95206ea05283f78908dbfb118f73c83f4951dcc06d77',
      ),
      _ffmpeg(
        'ffprobe',
        'win32-x64',
        'f309e6223ad89d2fe54bccd420a7709b66fd27540674e92309578ed491a43c8d',
      ),
    ],
  ),
  'macos-x64': TargetTools(
    os: 'macos',
    assets: [
      _ffmpeg(
        'ffmpeg',
        'darwin-x64',
        '929b375c1182d956c51f7ac25e0b2b0411fb01f6f407aa15c9758efeb4242106',
      ),
      _ffmpeg(
        'ffprobe',
        'darwin-x64',
        'd4da574d6e2e197bd259b47d69cf262df9e312af24ad960444f6d806d3d4c186',
      ),
    ],
    builds: const [_alassFromSource],
  ),
  'macos-arm64': TargetTools(
    os: 'macos',
    assets: [
      _ffmpeg(
        'ffmpeg',
        'darwin-arm64',
        '8923876afa8db5585022d7860ec7e589af192f441c56793971276d450ed3bbfa',
      ),
      _ffmpeg(
        'ffprobe',
        'darwin-arm64',
        'd986a8ec7b030899fe66a8a288ed809a3543338705a3ce178cfb85869c5d80be',
      ),
    ],
    builds: const [_alassFromSource],
  ),
};

/// Target of the machine running the script, e.g. `linux-x64`.
String hostTarget() {
  final os = Platform.isWindows
      ? 'windows'
      : Platform.isMacOS
      ? 'macos'
      : 'linux';
  final version = Platform.version;
  final arch = version.contains('arm64') || version.contains('aarch64')
      ? 'arm64'
      : 'x64';
  return '$os-$arch';
}

/// The build's tools folder for [target] and [mode] under [projectDir]
/// (Flutter's output layout), or null when the macOS app isn't built yet.
String? buildToolsDir(String projectDir, String target, String mode) {
  final [os, arch] = target.split('-');
  final build = p.join(projectDir, 'build');
  switch (os) {
    case 'linux':
      return p.join(build, 'linux', arch, mode, 'bundle', 'tools');
    case 'windows':
      final config = mode[0].toUpperCase() + mode.substring(1);
      return p.join(build, 'windows', arch, 'runner', config, 'tools');
    case 'macos':
      final config = mode[0].toUpperCase() + mode.substring(1);
      final products = Directory(
        p.join(build, 'macos', 'Build', 'Products', config),
      );
      if (!products.existsSync()) return null;
      for (final entry in products.listSync()) {
        if (entry is Directory && entry.path.endsWith('.app')) {
          return p.join(entry.path, 'Contents', 'MacOS', 'tools');
        }
      }
      return null;
  }
  return null;
}

/// SHA-256 of [file] as lower-case hex.
Future<String> sha256OfFile(File file) async =>
    (await sha256.bind(file.openRead()).first).toString();

/// Thrown when a download or check fails; the script stops on it.
class FetchError implements Exception {
  FetchError(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The executable bytes from a checked download.
List<int> unpackAsset(ToolAsset asset, List<int> downloaded) {
  switch (asset.unpack) {
    case Unpack.none:
      return downloaded;
    case Unpack.gzip:
      return gzip.decode(downloaded);
    case Unpack.zip:
      final archive = ZipDecoder().decodeBytes(downloaded);
      final entry = archive.findFile(asset.member!);
      final bytes = entry?.readBytes();
      if (bytes == null) {
        throw FetchError('${asset.member} is missing from ${asset.url}');
      }
      return bytes;
  }
}

/// Downloads [asset] into [cacheDir], or reuses the cached copy, and
/// checks its SHA-256. A file that doesn't match is deleted.
Future<File> fetchAsset(
  ToolAsset asset,
  Directory cacheDir, {
  HttpClient? client,
  void Function(String line) log = _log,
}) async {
  await cacheDir.create(recursive: true);
  final cached = File(p.join(cacheDir.path, asset.cacheName));
  if (cached.existsSync() && await sha256OfFile(cached) == asset.sha256) {
    log('  ${asset.tool}: cached ${p.basename(cached.path)}');
    return cached;
  }

  log('  ${asset.tool}: downloading ${asset.url}');
  final part = File('${cached.path}.part');
  final http =
      client ?? (HttpClient()..findProxy = HttpClient.findProxyFromEnvironment);
  try {
    final request = await http.getUrl(Uri.parse(asset.url));
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      await response.drain<void>();
      throw FetchError('${asset.url} answered ${response.statusCode}');
    }
    await response.pipe(part.openWrite());
  } on SocketException catch (e) {
    throw FetchError('${asset.url} could not be reached: ${e.message}');
  } on HttpException catch (e) {
    throw FetchError('${asset.url} failed: ${e.message}');
  } finally {
    if (client == null) http.close();
  }

  final actual = await sha256OfFile(part);
  if (actual != asset.sha256) {
    await part.delete();
    throw FetchError(
      'Checksum mismatch for ${asset.url}\n'
      '  expected ${asset.sha256}\n'
      '  got      $actual',
    );
  }
  log('  ${asset.tool}: sha256 ok');
  return part.rename(cached.path);
}

/// Writes the [bytes] of [tool] into [outDir] and makes it runnable.
Future<File> placeTool(
  String tool,
  List<int> bytes,
  Directory outDir, {
  required bool windows,
}) async {
  await outDir.create(recursive: true);
  final file = File(p.join(outDir.path, windows ? '$tool.exe' : tool));
  final tmp = File('${file.path}.tmp');
  await tmp.writeAsBytes(bytes, flush: true);
  if (!windows && !Platform.isWindows) {
    final chmod = await Process.run('chmod', ['755', tmp.path]);
    if (chmod.exitCode != 0) {
      throw FetchError('chmod failed on ${tmp.path}: ${chmod.stderr}');
    }
  }
  if (file.existsSync()) await file.delete();
  return tmp.rename(file.path);
}

/// Text of the TOOLS.txt notice written next to the tools.
String toolsNotice(String target, TargetTools tools) {
  final lines = <String>[
    'Tools bundled with Lume Video Player for subtitle sync ($target).',
    'Each runs as a separate program; none is linked into Lume.',
    '',
  ];
  for (final asset in tools.assets) {
    lines
      ..add('${asset.tool} ${asset.version} (${asset.license})')
      ..add('  from   ${asset.url}')
      ..add('  sha256 ${asset.sha256}');
  }
  for (final build in tools.builds) {
    lines
      ..add('${build.tool} ${build.version} (${build.license})')
      ..add('  built from the ${build.crate} crate with cargo');
  }
  lines.addAll([
    '',
    'Source code:',
    '  alass   https://github.com/kaegi/alass/tree/v$alassVersion',
    '  ffmpeg  https://ffmpeg.org/releases/ffmpeg-$ffmpegVersion.tar.xz',
    'GPL-3.0 text: https://www.gnu.org/licenses/gpl-3.0.txt',
  ]);
  return '${lines.join('\n')}\n';
}

Future<void> _buildFromSource(
  SourceBuild build,
  Directory cacheDir,
  Directory outDir,
) async {
  final root = p.join(cacheDir.path, 'cargo-${build.crate}-${build.version}');
  final binary = File(p.join(root, 'bin', build.tool));
  if (!binary.existsSync()) {
    _log(
      '  ${build.tool}: building ${build.crate} ${build.version} with cargo',
    );
    final ProcessResult result;
    try {
      result = await Process.run('cargo', build.cargoArgs(root));
    } on ProcessException {
      throw FetchError(
        '${build.tool} has no pinned binary for this target and cargo is '
        'not installed. Install Rust (https://rustup.rs), then run again.',
      );
    }
    if (result.exitCode != 0) {
      throw FetchError(
        'cargo install ${build.crate} failed:\n${result.stderr}',
      );
    }
  } else {
    _log('  ${build.tool}: cached cargo build');
  }
  await placeTool(
    build.tool,
    await binary.readAsBytes(),
    outDir,
    windows: false,
  );
}

void _log(String line) => stdout.writeln(line);

const _usage = '''
Usage: dart run tools/fetch_tools.dart [options]

  --target <os-arch>   linux-x64, linux-arm64, windows-x64, macos-x64 or
                       macos-arm64 (default: this machine)
  --mode <mode>        release, profile or debug build folder (default release)
  --out <dir>          put the tools here instead of the build folder
  --cache <dir>        download cache (default build/tools-cache)
  -h, --help           show this text''';

/// Parsed command line; null after --help.
@visibleForTesting
Map<String, String>? parseArgs(List<String> args) {
  final options = <String, String>{'mode': 'release'};
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '-h' || arg == '--help') return null;
    const names = ['--target', '--mode', '--out', '--cache'];
    if (!names.contains(arg)) throw FetchError('Unknown option $arg\n$_usage');
    if (i + 1 >= args.length) throw FetchError('$arg needs a value');
    options[arg.substring(2)] = args[++i];
  }
  final mode = options['mode']!;
  if (!const ['release', 'profile', 'debug'].contains(mode)) {
    throw FetchError('--mode must be release, profile or debug');
  }
  return options;
}

Future<void> main(List<String> args) async {
  try {
    final options = parseArgs(args);
    if (options == null) {
      _log(_usage);
      return;
    }
    final target = options['target'] ?? hostTarget();
    final tools = manifest[target];
    if (tools == null) {
      throw FetchError(
        'No tools pinned for $target. Known: ${manifest.keys.join(', ')}',
      );
    }
    final project = p.normalize(
      p.join(p.dirname(Platform.script.toFilePath()), '..'),
    );
    final outPath =
        options['out'] ?? buildToolsDir(project, target, options['mode']!);
    if (outPath == null) {
      throw FetchError(
        'No built app found for $target. '
        'Run flutter build first, or pass --out.',
      );
    }
    final outDir = Directory(outPath);
    final cacheDir = Directory(
      options['cache'] ?? p.join(project, 'build', 'tools-cache'),
    );

    _log('Fetching tools for $target into $outPath');
    // Check every download before placing anything.
    final checked = <ToolAsset, File>{};
    for (final asset in tools.assets) {
      checked[asset] = await fetchAsset(asset, cacheDir);
    }
    for (final MapEntry(key: asset, value: file) in checked.entries) {
      final bytes = unpackAsset(asset, await file.readAsBytes());
      final placed = await placeTool(
        asset.tool,
        bytes,
        outDir,
        windows: tools.isWindows,
      );
      _log('  placed ${p.basename(placed.path)}');
    }
    for (final build in tools.builds) {
      await _buildFromSource(build, cacheDir, outDir);
      _log('  placed ${build.tool}');
    }
    await File(p.join(outDir.path, 'TOOLS.txt'))
        .writeAsString(toolsNotice(target, tools));
    _log('Done.');
  } on FetchError catch (e) {
    stderr.writeln('fetch_tools: $e');
    exitCode = 1;
  }
}
