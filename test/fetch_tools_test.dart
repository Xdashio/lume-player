import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import '../tools/fetch_tools.dart';

void main() {
  group('manifest', () {
    test('every target gets alass-cli, ffmpeg and ffprobe once', () {
      for (final MapEntry(key: target, value: tools) in manifest.entries) {
        final names = [
          ...tools.assets.map((a) => a.tool),
          ...tools.builds.map((b) => b.tool),
        ]..sort();
        expect(names, ['alass-cli', 'ffmpeg', 'ffprobe'], reason: target);
      }
    });

    test('downloads are pinned GitHub release assets with SHA-256', () {
      final hex = RegExp(r'^[0-9a-f]{64}$');
      for (final tools in manifest.values) {
        for (final asset in tools.assets) {
          expect(asset.sha256, matches(hex), reason: asset.url);
          expect(
            asset.url,
            anyOf(
              startsWith(
                'https://github.com/kaegi/alass/releases/download/v$alassVersion/',
              ),
              startsWith(
                'https://github.com/eugeneware/ffmpeg-static/releases/download/b$ffmpegVersion/',
              ),
            ),
          );
          if (asset.unpack == Unpack.zip) expect(asset.member, isNotNull);
        }
      }
    });

    test('alass is built from the pinned crate where no binary exists', () {
      for (final target in ['macos-x64', 'macos-arm64', 'linux-arm64']) {
        final build = manifest[target]!.builds.single;
        expect(build.cargoArgs('/c'), [
          'install',
          'alass-cli',
          '--version',
          alassVersion,
          '--locked',
          '--root',
          '/c',
        ]);
      }
    });
  });

  group('buildToolsDir', () {
    test('Linux and Windows follow the Flutter build layout', () {
      expect(
        buildToolsDir('/src', 'linux-x64', 'release'),
        p.join('/src', 'build', 'linux', 'x64', 'release', 'bundle', 'tools'),
      );
      expect(
        buildToolsDir('/src', 'windows-x64', 'debug'),
        p.join('/src', 'build', 'windows', 'x64', 'runner', 'Debug', 'tools'),
      );
    });

    test('macOS goes inside the built .app, null before a build', () {
      final root = Directory.systemTemp.createTempSync('lume_fetch_');
      addTearDown(() => root.deleteSync(recursive: true));
      expect(buildToolsDir(root.path, 'macos-arm64', 'release'), isNull);

      final app = p.join(
        root.path,
        'build',
        'macos',
        'Build',
        'Products',
        'Release',
        'lume.app',
      );
      Directory(app).createSync(recursive: true);
      expect(
        buildToolsDir(root.path, 'macos-arm64', 'release'),
        p.join(app, 'Contents', 'MacOS', 'tools'),
      );
    });
  });

  group('unpackAsset', () {
    final exe = utf8.encode('binary');

    ToolAsset asset(Unpack unpack, {String? member}) => ToolAsset(
      tool: 'ffmpeg',
      version: '1',
      license: 'GPL-3.0',
      url: 'https://example.test/x',
      sha256: '0' * 64,
      unpack: unpack,
      member: member,
    );

    test('raw and gzip downloads', () {
      expect(unpackAsset(asset(Unpack.none), exe), exe);
      expect(unpackAsset(asset(Unpack.gzip), gzip.encode(exe)), exe);
    });

    test('zip member, and an error when it is missing', () {
      final zip = ZipEncoder().encode(
        Archive()..addFile(ArchiveFile.bytes('pkg/bin/tool.exe', exe)),
      );
      expect(
        unpackAsset(asset(Unpack.zip, member: 'pkg/bin/tool.exe'), zip),
        exe,
      );
      expect(
        () => unpackAsset(asset(Unpack.zip, member: 'other.exe'), zip),
        throwsA(isA<FetchError>()),
      );
    });
  });

  group('fetchAsset', () {
    late Directory cache;
    late HttpServer server;
    late HttpClient client;
    var requests = 0;
    final body = utf8.encode('pinned tool bytes');

    setUp(() async {
      cache = Directory.systemTemp.createTempSync('lume_cache_');
      requests = 0;
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
        ..listen((request) {
          requests++;
          request.response
            ..add(body)
            ..close();
        });
      client = HttpClient()..findProxy = (_) => 'DIRECT';
    });

    tearDown(() async {
      client.close(force: true);
      await server.close(force: true);
      cache.deleteSync(recursive: true);
    });

    ToolAsset asset(String hash) => ToolAsset(
      tool: 'ffmpeg',
      version: '1',
      license: 'GPL-3.0',
      url: 'http://127.0.0.1:${server.port}/ffmpeg.gz',
      sha256: hash,
    );

    test('keeps a download whose checksum matches and reuses it', () async {
      final good = asset(sha256.convert(body).toString());
      final file = await fetchAsset(good, cache, client: client, log: (_) {});
      expect(await file.readAsBytes(), body);
      expect(requests, 1);

      await fetchAsset(good, cache, client: client, log: (_) {});
      expect(requests, 1);
    });

    test('a checksum mismatch fails and leaves nothing behind', () async {
      await expectLater(
        fetchAsset(asset('f' * 64), cache, client: client, log: (_) {}),
        throwsA(
          isA<FetchError>().having(
            (e) => e.message,
            'message',
            contains('Checksum mismatch'),
          ),
        ),
      );
      expect(cache.listSync(), isEmpty);
    });

    test('a changed cached file is downloaded again', () async {
      final good = asset(sha256.convert(body).toString());
      File(p.join(cache.path, good.cacheName)).writeAsStringSync('tampered');
      final file = await fetchAsset(good, cache, client: client, log: (_) {});
      expect(await file.readAsBytes(), body);
      expect(requests, 1);
    });
  });

  group('placeTool', () {
    late Directory out;

    setUp(() => out = Directory.systemTemp.createTempSync('lume_out_'));
    tearDown(() => out.deleteSync(recursive: true));

    test('writes a runnable file', () async {
      final file = await placeTool('ffprobe', [1, 2], out, windows: false);
      expect(p.basename(file.path), 'ffprobe');
      expect(file.statSync().mode & 0x49, isNot(0));
    }, skip: Platform.isWindows ? 'POSIX permissions' : null);

    test('Windows tools get .exe', () async {
      final file = await placeTool('alass-cli', [1], out, windows: true);
      expect(p.basename(file.path), 'alass-cli.exe');
    });
  });

  test('parseArgs', () {
    expect(parseArgs([]), {'mode': 'release'});
    expect(parseArgs(['--target', 'windows-x64', '--out', 'o']), {
      'mode': 'release',
      'target': 'windows-x64',
      'out': 'o',
    });
    expect(parseArgs(['--help']), isNull);
    expect(() => parseArgs(['--mode', 'fast']), throwsA(isA<FetchError>()));
    expect(() => parseArgs(['--out']), throwsA(isA<FetchError>()));
    expect(() => parseArgs(['-x']), throwsA(isA<FetchError>()));
  });

  test('TOOLS.txt names versions, licences, sources and checksums', () {
    final text = toolsNotice('linux-x64', manifest['linux-x64']!);
    expect(text, contains('alass-cli $alassVersion (GPL-3.0)'));
    expect(text, contains('ffmpeg $ffmpegVersion (GPL-3.0)'));
    expect(text, contains(manifest['linux-x64']!.assets.first.sha256));
    expect(
      text,
      contains('https://github.com/kaegi/alass/tree/v$alassVersion'),
    );
  });
}
