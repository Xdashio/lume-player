import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/services/logging_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:media_kit/media_kit.dart';

/// Bootstrap for Lume.
///
/// MediaKit.ensureInitialized() is called before running the app;
/// single-instance handling is added in Phase 1 (docs/02-ARCHITECTURE.md).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  // Reference one glyph per Lucide font so release builds subset them.
  LucideIcons.forceCompileTimeTreeShaking();

  // Open the database using path_provider (no hardcoded paths).
  final database = await AppDatabase.openDefault();

  // Initialize logging service.
  final logging = LoggingService();
  await logging.initialize();

  // Create provider container with overrides.
  final container = ProviderContainer(
    overrides: [
      appDatabaseProvider.overrideWithValue(database),
    ],
  );

  // Ensure services are initialized.
  await container.read(settingsServiceProvider).loadAll();
  await container.read(loggingServiceProvider).initialize();

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: LumeApp(router: createRouter()),
    ),
  );
}
