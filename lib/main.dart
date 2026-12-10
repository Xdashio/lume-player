import 'package:flutter/widgets.dart';

import 'package:lume/app.dart';

/// Bootstrap for Lume.
///
/// MediaKit.ensureInitialized() and single-instance handling are added in
/// later phases (see docs/02-ARCHITECTURE.md — `main.dart`).
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const LumeApp());
}
