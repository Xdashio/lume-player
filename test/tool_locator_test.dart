import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/services/tool_locator.dart';
import 'package:path/path.dart' as p;

void main() {
  group('ToolLocator on Linux/macOS', () {
    // Files that "exist and can run" in each test.
    late Set<String> runnable;

    ToolLocator locator({String path = '/usr/local/bin:/usr/bin'}) =>
        ToolLocator(
          executablePath: '/opt/lume/lume',
          environment: {'PATH': path},
          isWindows: false,
          isExecutable: runnable.contains,
        );

    setUp(() => runnable = {});

    test('bundled tools folder sits next to the executable', () {
      expect(locator().bundledDir, '/opt/lume/tools');
    });

    test('bundled tool wins over PATH', () {
      runnable = {'/opt/lume/tools/ffmpeg', '/usr/bin/ffmpeg'};
      expect(
        locator().locate(BundledTool.ffmpeg),
        const ToolLocation('/opt/lume/tools/ffmpeg', ToolSource.bundled),
      );
    });

    test('falls back to PATH when the bundled tool is missing', () {
      runnable = {'/usr/bin/ffprobe'};
      expect(
        locator().locate(BundledTool.ffprobe),
        const ToolLocation('/usr/bin/ffprobe', ToolSource.path),
      );
    });

    test('PATH folders are tried in order', () {
      runnable = {'/usr/local/bin/ffmpeg', '/usr/bin/ffmpeg'};
      expect(
        locator().locate(BundledTool.ffmpeg)!.path,
        '/usr/local/bin/ffmpeg',
      );
    });

    test('empty PATH entries are skipped', () {
      runnable = {'/usr/bin/ffmpeg'};
      expect(
        locator(path: '::/usr/bin:').locate(BundledTool.ffmpeg)!.path,
        '/usr/bin/ffmpeg',
      );
    });

    test('alass on PATH may be named alass-cli or alass', () {
      runnable = {'/usr/bin/alass'};
      expect(locator().locate(BundledTool.alass)!.path, '/usr/bin/alass');
      runnable = {'/usr/bin/alass', '/usr/bin/alass-cli'};
      expect(locator().locate(BundledTool.alass)!.path, '/usr/bin/alass-cli');
    });

    test('bundled alass must be alass-cli', () {
      runnable = {'/opt/lume/tools/alass', '/usr/bin/alass-cli'};
      expect(
        locator().locate(BundledTool.alass),
        const ToolLocation('/usr/bin/alass-cli', ToolSource.path),
      );
    });

    test('a tool in neither place is null', () {
      expect(locator().locate(BundledTool.alass), isNull);
      expect(
        ToolLocator(
          executablePath: '/opt/lume/lume',
          environment: const {},
          isWindows: false,
          isExecutable: runnable.contains,
        ).locate(BundledTool.ffmpeg),
        isNull,
      );
    });

    test('locateAll lists every tool', () {
      runnable = {'/opt/lume/tools/alass-cli', '/usr/bin/ffmpeg'};
      expect(locator().locateAll(), {
        BundledTool.alass: const ToolLocation(
          '/opt/lume/tools/alass-cli',
          ToolSource.bundled,
        ),
        BundledTool.ffmpeg: const ToolLocation(
          '/usr/bin/ffmpeg',
          ToolSource.path,
        ),
        BundledTool.ffprobe: null,
      });
    });

    test('alassEnvironment points alass at the tools found', () {
      runnable = {'/opt/lume/tools/ffmpeg', '/usr/bin/ffprobe'};
      expect(locator().alassEnvironment(), {
        'ALASS_FFMPEG_PATH': '/opt/lume/tools/ffmpeg',
        'ALASS_FFPROBE_PATH': '/usr/bin/ffprobe',
      });
      runnable = {};
      expect(locator().alassEnvironment(), isEmpty);
    });
  });

  group('ToolLocator on Windows', () {
    late Set<String> runnable;

    ToolLocator locator(Map<String, String> env) => ToolLocator(
      executablePath: r'C:\Program Files\Lume\lume.exe',
      environment: env,
      isWindows: true,
      isExecutable: runnable.contains,
    );

    setUp(() => runnable = {});

    test('bundled .exe wins over PATH', () {
      runnable = {
        r'C:\Program Files\Lume\tools\alass-cli.exe',
        r'C:\bin\alass-cli.exe',
      };
      expect(
        locator({'Path': r'C:\bin'}).locate(BundledTool.alass),
        const ToolLocation(
          r'C:\Program Files\Lume\tools\alass-cli.exe',
          ToolSource.bundled,
        ),
      );
    });

    test('PATH uses ; and the variable name in any case', () {
      runnable = {r'D:\ffmpeg\bin\ffmpeg.exe'};
      expect(
        locator({'Path': r'C:\Windows;D:\ffmpeg\bin'})
            .locate(BundledTool.ffmpeg),
        const ToolLocation(r'D:\ffmpeg\bin\ffmpeg.exe', ToolSource.path),
      );
    });

    test('files without .exe are not taken', () {
      runnable = {r'C:\bin\ffmpeg'};
      expect(locator({'PATH': r'C:\bin'}).locate(BundledTool.ffmpeg), isNull);
    });
  });

  group('ToolLocator with real files', () {
    late Directory root;

    setUp(() => root = Directory.systemTemp.createTempSync('lume_tools_'));
    tearDown(() => root.deleteSync(recursive: true));

    File touch(String path, {bool executable = true}) {
      final file = File(path)
        ..createSync(recursive: true)
        ..writeAsStringSync('#!/bin/sh\n');
      if (executable) {
        Process.runSync('chmod', ['+x', path]);
      }
      return file;
    }

    test('a bundled file that cannot run is skipped for PATH', () {
      final app = p.join(root.path, 'app');
      final bin = p.join(root.path, 'bin');
      touch(p.join(app, 'tools', 'ffmpeg'), executable: false);
      touch(p.join(bin, 'ffmpeg'));
      final locator = ToolLocator(
        executablePath: p.join(app, 'lume'),
        environment: {'PATH': bin},
        isWindows: false,
      );
      expect(
        locator.locate(BundledTool.ffmpeg),
        ToolLocation(p.join(bin, 'ffmpeg'), ToolSource.path),
      );

      touch(p.join(app, 'tools', 'ffmpeg'));
      expect(
        locator.locate(BundledTool.ffmpeg),
        ToolLocation(p.join(app, 'tools', 'ffmpeg'), ToolSource.bundled),
      );
    }, skip: Platform.isWindows ? 'POSIX permissions' : null);

    test('a folder with the tool name is not a tool', () {
      final app = p.join(root.path, 'app');
      Directory(p.join(app, 'tools', 'ffprobe')).createSync(recursive: true);
      final locator = ToolLocator(
        executablePath: p.join(app, 'lume'),
        environment: const {'PATH': ''},
        isWindows: false,
      );
      expect(locator.locate(BundledTool.ffprobe), isNull);
    }, skip: Platform.isWindows ? 'POSIX paths' : null);
  });
}
