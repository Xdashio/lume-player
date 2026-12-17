import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Clears the queue but the song playing, then says so on a toast with
/// Undo, which puts the songs back (UX-05). Used by every Clear button.
Future<void> clearQueue(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final music = ref.read(musicPlaybackProvider.notifier);
  await music.clear();
  if (!context.mounted) return;
  unawaited(
    showToast(
      context,
      l10n.queueCleared,
      duration: LumeMotion.toastWithAction,
      actions: [
        (label: l10n.toastUndo, onPressed: () => unawaited(music.undoClear())),
      ],
    ),
  );
}
