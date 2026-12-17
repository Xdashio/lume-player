import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/app.dart';
import 'package:lume/core/media_files.dart';
import 'package:lume/core/router.dart';
import 'package:lume/core/third_party_licenses.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/equalizer/application/eq_controller.dart';
import 'package:lume/features/media_session/application/media_session_controller.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/open_files/data/single_instance.dart';
import 'package:lume/features/video_player/application/decoder_log.dart';
import 'package:lume/services/library_service.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/media_kit_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:lume/services/tool_locator.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path/path.dart' as p;
import 'package:window_manager/window_manager.dart';

/// Bootstrap for Lume (docs/02 — main.dart).
///
/// Order: single instance (a second launch hands its files over and
/// exits), MediaKit, window, database and services, then the app. Files
/// named on the command line open once the first frame is up.
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  registerThirdPartyLicenses();

  final files = filesFromArgs(args);
  final forwarded = StreamController<List<String>>();
  final instance = platformSingleInstance();
  final isRunningInstance = await instance.claim(files, onArgs: forwarded.add);
  if (!isRunningInstance) exit(0);

  MediaKit.ensureInitialized();
  await windowManager.ensureInitialized();

  // Reference one glyph per Lucide font so release builds subset them.
  LucideIcons.forceCompileTimeTreeShaking();

  // Open the database using path_provider (no hardcoded paths).
  final database = await AppDatabase.openDefault();
  final settings =
      (await SettingsService(database).loadAll()).valueOrNull ??
      const AppSettings();

  // Initialize logging service.
  final logging = LoggingService();
  await logging.initialize();

  // Create provider container with overrides.
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
      playerEngineProvider.overrideWithValue(
        MediaKitEngine(
          configuration: const PlayerConfiguration(logLevel: MPVLogLevel.warn),
          settings: settings,
        ),
      ),
    ],
  );

  // Ensure services are initialized.
  await container.read(settingsServiceProvider).loadAll();
  await container.read(loggingServiceProvider).initialize();
  _logTools(container);

  final openFiles = container.read(openFilesControllerProvider.notifier);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: LumeApp(router: createRouter()),
    ),
  );

  // The app listens for opens once it is built.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (files.isNotEmpty) unawaited(openFiles.openPaths(files));
    _rescanLibrary(container);
    // The queue from last time waits, paused (P6-02).
    unawaited(container.read(musicPlaybackProvider.notifier).restore());
    // The saved equalizer goes back on (P6-05).
    unawaited(container.read(eqControllerProvider.notifier).restore());
    // Media keys and the OS now-playing controls (P6-06).
    unawaited(container.read(mediaSessionControllerProvider.notifier).start());
    // How each video is decoded goes to lume.log (scratches on screen).
    container.read(decoderLogProvider);
    forwarded.stream.listen((paths) async {
      await _bringToFront();
      final forwardedFiles = filesFromArgs(paths);
      if (forwardedFiles.isNotEmpty) {
        await openFiles.openPaths(forwardedFiles);
      }
    });
  });
}

/// File paths among command-line [args], made absolute against the
/// current folder so they still work when sent to another process.
/// Flags (anything starting with `-`) are left out.
List<String> filesFromArgs(List<String> args) => [
  for (final arg in args)
    if (arg.isNotEmpty && !arg.startsWith('-'))
      localPath(p.join(Directory.current.path, arg)),
];

/// Logs where the subtitle-sync tools were found (docs/09 — Bundled tools).
void _logTools(ProviderContainer container) {
  final log = container.read(loggingServiceProvider);
  final tools = container.read(toolLocatorProvider).locateAll();
  for (final MapEntry(key: tool, value: where) in tools.entries) {
    final text = where == null
        ? 'not found'
        : '${where.source.name} ${where.path}';
    unawaited(log.info('tools', '${tool.bundledName}: $text'));
  }
}

/// Rescans the music folders in the background on launch (P5-01).
void _rescanLibrary(ProviderContainer container) {
  final log = container.read(loggingServiceProvider);
  unawaited(
    container
        .read(libraryServiceProvider)
        .scanAll()
        .then<void>(
          (_) {},
          onError: (Object e) => log.warning('library', 'scan failed: $e'),
        ),
  );
}

/// Shows and focuses the window after a second launch (docs/01 G4).
Future<void> _bringToFront() async {
  try {
    if (await windowManager.isMinimized()) await windowManager.restore();
    await windowManager.show();
    await windowManager.focus();
  } on Object catch (_) {
    // Best effort: the files still open.
  }
}
