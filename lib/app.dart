import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/theme/window_brightness.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/features/music_library/presentation/mini_bar.dart';
import 'package:lume/features/now_playing/presentation/now_playing_view.dart';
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
        child: OpenFilesScope(
          router: router,
          child: WatchSessionScope(child: child ?? const SizedBox.shrink()),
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

/// App shell: left rail (Home · Music · Settings) + routed content, with
/// the music mini bar along the bottom, Now Playing over it all when open,
/// and the music keys (docs/08).
///
/// Rendered by the `ShellRoute` for `/home`, `/music` and `/settings`.
/// The `/player` route sits outside the shell — the video player never
/// shows the rail (docs/07 — navigation map).
class AppShell extends StatelessWidget {
  /// Creates the shell around [child], highlighting the rail item matching
  /// [currentPath].
  const AppShell({required this.currentPath, required this.child, super.key});

  /// Path of the active route (e.g. `/music`).
  final String currentPath;

  /// The routed screen.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MusicShortcuts(
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppRail(currentPath: currentPath),
                      Expanded(child: child),
                    ],
                  ),
                ),
                MiniBar(currentPath: currentPath),
              ],
            ),
            // Opened from the mini bar; covers the rail and the bar too.
            const NowPlayingOverlay(),
          ],
        ),
      ),
    );
  }
}

/// Left navigation rail with the Lume logo (docs/07 — App shell).
class AppRail extends StatelessWidget {
  /// Creates the rail, highlighting [currentPath].
  const AppRail({required this.currentPath, super.key});

  /// Width of the rail.
  static const width = 104.0;

  /// Path of the active route.
  final String currentPath;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = [
      (path: '/home', icon: LucideIcons.home, label: l10n.navHome),
      (path: '/music', icon: LucideIcons.music, label: l10n.navMusic),
      (path: '/settings', icon: LucideIcons.settings, label: l10n.navSettings),
    ];

    return Container(
      width: width,
      color: context.lume.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          vertical: LumeSpacing.lg,
          horizontal: LumeSpacing.sm,
        ),
        child: Column(
          children: [
            const _RailLogo(),
            const SizedBox(height: LumeSpacing.xl),
            for (final item in items)
              _RailItem(
                icon: item.icon,
                label: item.label,
                selected:
                    currentPath == item.path ||
                    currentPath.startsWith('${item.path}/'),
                onTap: () => context.go(item.path),
              ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

/// The rounded-square play logo at the top of the rail.
class _RailLogo extends StatelessWidget {
  const _RailLogo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [context.lume.accent, context.lume.accentHover],
        ),
        borderRadius: BorderRadius.circular(LumeRadius.md),
      ),
      alignment: Alignment.center,
      child: Icon(LucideIcons.play, color: context.lume.onAccent),
    );
  }
}

/// One navigation entry: icon over label; selected entries get the
/// [LumeColors.accentMuted] background with an [LumeColors.accent] icon and
/// an [LumeColors.accentHover] label, which keeps text at 4.5:1 on the muted
/// background (docs/06 — components, Accessibility).
class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? context.lume.accent
        : context.lume.textSecondary;
    final text = selected
        ? context.lume.accentHover
        : context.lume.textSecondary;
    final background = selected ? context.lume.accentMuted : null;
    final radius = BorderRadius.circular(LumeRadius.md);

    return Padding(
      padding: const EdgeInsets.only(bottom: LumeSpacing.xs),
      child: Semantics(
        selected: selected,
        child: Tooltip(
          message: label,
          child: FocusRing(
            borderRadius: radius,
            child: InkWell(
              onTap: onTap,
              borderRadius: radius,
              child: AnimatedContainer(
                duration: LumeMotion.durationOf(context, LumeMotion.fast),
                curve: LumeMotion.fastCurve,
                padding: const EdgeInsets.symmetric(
                  vertical: LumeSpacing.sm,
                  horizontal: LumeSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(LumeRadius.md),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, color: foreground),
                    const SizedBox(height: LumeSpacing.xs),
                    Text(label, style: LumeType.body.copyWith(color: text)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
