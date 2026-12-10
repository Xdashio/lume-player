import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';

/// Bootstrap for Lume.
///
/// MediaKit.ensureInitialized() and single-instance handling are added in
/// later phases (see docs/02-ARCHITECTURE.md — `main.dart`).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Reference one glyph per Lucide font so release builds subset them.
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(LumeApp(router: createRouter()));
}
