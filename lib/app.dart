import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget of the Lume application.
///
/// P0-01 delivers a blank dark window titled "Lume". Routing
/// (`MaterialApp.router` + go_router), design tokens and the app shell land
/// in P0-02 (see docs/11-ROADMAP.md).
class LumeApp extends StatelessWidget {
  /// Creates the Lume application.
  const LumeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      // TODO(P0-02): move to lib/core/theme/theme.dart and build from tokens
      //               (docs/06-DESIGN-SPEC.md — dark theme only in v1).
      theme: ThemeData.dark(useMaterial3: true),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      // TODO(P0-02): replace with the app shell (left rail + routes).
      home: const ColoredBox(color: Colors.black),
    );
  }
}
