import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Whether shortcuts use ⌘ instead of Ctrl.
bool get _isMac => defaultTargetPlatform == TargetPlatform.macOS;

/// Ctrl+O, or ⌘O on macOS: Open file (docs/08).
SingleActivator get openFileActivator =>
    SingleActivator(LogicalKeyboardKey.keyO, control: !_isMac, meta: _isMac);

/// The Open file shortcut as shown to the user.
String openFileShortcutLabel(AppLocalizations l10n) =>
    _isMac ? l10n.shortcutOpenFileMac : l10n.shortcutOpenFile;

/// Wraps the whole app: Ctrl+O works on every screen, and the player
/// shows whenever videos are opened, wherever they came from (picker,
/// drop, command line, a second launch).
class OpenFilesScope extends ConsumerWidget {
  /// Creates the scope; [router] is used to show the player.
  const OpenFilesScope({required this.router, required this.child, super.key});

  /// The app's router.
  final GoRouter router;

  /// The rest of the app.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<int>(openFilesControllerProvider, (previous, next) {
      if (next > (previous ?? 0)) router.go('/player');
    });
    return CallbackShortcuts(
      bindings: {
        openFileActivator: () => unawaited(pickAndOpenFiles(context, ref)),
      },
      child: child,
    );
  }
}

/// Shows the file dialog and opens the pick; a failure becomes a toast.
Future<void> pickAndOpenFiles(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final result = await ref
      .read(openFilesControllerProvider.notifier)
      .pickAndOpen(label: l10n.openFileFilterVideos);
  if (!context.mounted) return;
  if (result case Failure(:final error)) {
    unawaited(showToast(context, openErrorMessage(l10n, error)));
  }
}

/// Shows the subtitle file dialog (Subtitles page → Upload subtitle file)
/// and loads the pick onto the playing video, with a toast either way.
Future<void> pickAndLoadSubtitles(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final result = await ref
      .read(openFilesControllerProvider.notifier)
      .pickSubtitles(label: l10n.openFileFilterSubtitles);
  if (!context.mounted) return;
  switch (result) {
    case Success(value: OpenOutcome.subtitle):
      unawaited(showToast(context, l10n.openSubtitleLoaded));
    case Success():
      break;
    case Failure(:final error):
      unawaited(showToast(context, openErrorMessage(l10n, error)));
  }
}

/// Opens dropped [paths]; tells the user about loaded subtitles and
/// about failures.
Future<void> openDroppedFiles(
  BuildContext context,
  WidgetRef ref,
  List<String> paths,
) async {
  final l10n = AppLocalizations.of(context);
  final result = await ref
      .read(openFilesControllerProvider.notifier)
      .openPaths(paths);
  if (!context.mounted) return;
  switch (result) {
    case Success(value: OpenOutcome.subtitle):
      unawaited(showToast(context, l10n.openSubtitleLoaded));
    case Success():
      break;
    case Failure(:final error):
      unawaited(showToast(context, openErrorMessage(l10n, error)));
  }
}

/// The toast text for an open that failed with [error].
String openErrorMessage(AppLocalizations l10n, LumeError error) =>
    switch (error.code) {
      LumeErrorCode.fileNotFound => l10n.openErrorNotFound,
      LumeErrorCode.unsupportedFormat => l10n.openErrorUnsupported,
      _ => l10n.openErrorFailed,
    };
