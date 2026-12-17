import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/shell/nav_history.dart';
import 'package:lume/core/shell/nav_toolbar.dart';
import 'package:lume/core/shell/sidebar.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/window_brightness.dart';
import 'package:lume/features/music_library/presentation/mini_bar.dart';
import 'package:lume/features/now_playing/presentation/now_playing_view.dart';
import 'package:lume/features/now_playing/presentation/right_panel.dart';
import 'package:lume/features/open_files/presentation/open_files_scope.dart';
import 'package:lume/features/video_player/presentation/watch_session_scope.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

/// Root widget of the Lume application: theming, localization and the
/// router (docs/02 — `app.dart`).
class LumeApp extends ConsumerWidget {
  /// Creates the Lume application.
  const LumeApp({required this.router, super.key});

  /// The app's route table (see `lib/core/router.dart`).
  final GoRouter router;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      appSettingsControllerProvider.select(
        (s) => themeModeFrom(s.value?.themeMode),
      ),
    );
    return MaterialApp.router(
      routerConfig: router,
      builder: (context, child) => WindowBrightnessSync(
        child: NavHistoryScope(
          router: router,
          child: OpenFilesScope(
            router: router,
            child: WatchSessionScope(child: child ?? const SizedBox.shrink()),
          ),
        ),
      ),
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: lumeTheme(LumePalette.light),
      darkTheme: lumeTheme(),
      themeMode: mode,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    );
  }
}

/// Maps the `ui.themeMode` setting to Flutter's [ThemeMode]; anything
/// unknown (or settings not loaded yet) follows the system.
ThemeMode themeModeFrom(String? value) => switch (value) {
  'dark' => ThemeMode.dark,
  'light' => ThemeMode.light,
  _ => ThemeMode.system,
};

/// App shell: the sidebar (Watch · Listen · Playlists · Settings), the
/// Back/Forward toolbar over the routed content (D-05), the right panel
/// for lyrics and the queue on wide windows (D-07), the music mini bar
/// along the bottom, Now Playing over
/// it all when open, and the music keys (docs/08).
///
/// Rendered by the `ShellRoute` for `/home`, `/music` and `/settings`.
/// The `/player` route sits outside the shell — the video player never
/// shows the sidebar (docs/07 — navigation map).
class AppShell extends StatelessWidget {
  /// Creates the shell around [child], highlighting the sidebar item matching
  /// [currentPath].
  const AppShell({required this.currentPath, required this.child, super.key});

  /// Path of the active route (e.g. `/music`).
  final String currentPath;

  /// The routed screen.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SidebarShortcut(
      child: AppShortcuts(
        child: HistoryShortcuts(
          child: MusicShortcuts(
            child: Scaffold(
              body: Stack(
                fit: StackFit.expand,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Toasts from the pages, sidebar and right panel sit
                      // in this part, so they float above the mini bar
                      // rather than over its seek bar (UX-05).
                      Expanded(
                        child: ScaffoldMessenger(
                          child: Scaffold(
                            backgroundColor: Colors.transparent,
                            body: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Sidebar(currentPath: currentPath),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      NavToolbar(currentPath: currentPath),
                                      Expanded(child: child),
                                    ],
                                  ),
                                ),
                                const RightPanel(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      MiniBar(currentPath: currentPath),
                    ],
                  ),
                  // Opened from the mini bar; covers the sidebar and the bar.
                  const NowPlayingOverlay(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
