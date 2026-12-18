import 'dart:async';
import 'dart:io';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/app.dart';
import 'package:lume/core/media_files.dart';
import 'package:lume/core/perf_timer.dart';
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
import 'package:lume/services/video_library.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path/path.dart' as p;
import 'package:window_manager/window_manager.dart';

/// Bootstrap for Lume (docs/02 — main.dart).
///
/// Order: single instance (a second launch hands its files over and
/// exits), MediaKit, window, database and services, then the app. Files
/// named on the command line open once the first frame is up.
Future<void> main(List<String> args) async {
  StartupTimer.start();
  WidgetsFlutterBinding.ensureInitialized();
  registerThirdPartyLicenses();

  final files = filesFromArgs(args);
  final forwarded = StreamController<List<String>>();
  final instance = platformSingleInstance();
  final isRunningInstance = await instance.claim(files, onArgs: forwarded.add);
  if (!isRunningInstance) exit(0);

  StartupTimer.mark('single instance');
  MediaKit.ensureInitialized();
  await windowManager.ensureInitialized();
  StartupTimer.mark('window');

  // Open the database using path_provider (no hardcoded paths).
  final database = await AppDatabase.openDefault();
  final settings =
      (await SettingsService(database).loadAll()).valueOrNull ??
      const AppSettings();
  StartupTimer.mark('database');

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

  // The log opens once, through the provider everything else reads.
  final log = container.read(loggingServiceProvider);
  await log.initialize();

  final openFiles = container.read(openFilesControllerProvider.notifier);

  StartupTimer.mark('services');
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: LumeApp(router: createRouter()),
    ),
  );

  // Cold start ends when Home is on screen (docs/01: under 1.5 s).
  unawaited(
    WidgetsBinding.instance.waitUntilFirstFrameRasterized.then((_) {
      StartupTimer.mark('first frame');
      return log.info('startup', StartupTimer.summary());
    }),
  );

  if (Platform.environment['LUME_PERF'] == '1') _logFrames(log);

  // The app listens for opens once it is built.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    // Probing for the sync tools touches the disk, so it waits too.
    _logTools(container);
    if (files.isNotEmpty) unawaited(openFiles.openPaths(files));
    _rescanLibrary(container);
    _rescanVideos(container);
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

/// Logs frame times every 5 s (run with `LUME_PERF=1`, P8-05).
void _logFrames(LoggingService log) {
  final stats = FrameStats();
  SchedulerBinding.instance.addTimingsCallback((timings) {
    for (final t in timings) {
      stats.add(
        buildUs: t.buildDuration.inMicroseconds,
        rasterUs: t.rasterDuration.inMicroseconds,
      );
    }
  });
  Timer.periodic(const Duration(seconds: 5), (_) {
    final line = stats.takeSummary();
    if (line != null) unawaited(log.info('frames', line));
  });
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

/// Rescans the video folders in the background on launch (V-06).
void _rescanVideos(ProviderContainer container) {
  final log = container.read(loggingServiceProvider);
  final service = container.read(videoLibraryServiceProvider)
    ..log ??= (line) => unawaited(log.info('videos', line));
  unawaited(
    service.scanAll().then<void>(
      (_) {},
      onError: (Object e) => log.warning('videos', 'scan failed: $e'),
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
