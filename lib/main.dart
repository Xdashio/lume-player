import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:media_kit/media_kit.dart';

/// Bootstrap for Lume.
///
/// MediaKit.ensureInitialized() is called before running the app;
/// single-instance handling is added in Phase 1 (docs/02-ARCHITECTURE.md).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  // Reference one glyph per Lucide font so release builds subset them.
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(LumeApp(router: createRouter()));
}
