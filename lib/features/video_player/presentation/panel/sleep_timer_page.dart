import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/video_player/application/sleep_timer.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/time_format.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The Sleep timer row's value on the panel home: the countdown, "End of
/// file", or null when off.
String? sleepTimerValue(SleepTimerState timer, AppLocalizations l10n) =>
    switch (timer.mode) {
      SleepMode.off => null,
      SleepMode.minutes => formatPlaybackTime(timer.remaining),
      SleepMode.endOfFile => l10n.panelSleepEndOfFile,
    };

/// The Sleep timer page (docs/07): Off · 15 · 30 · 45 · 60 · 90 min · End
/// of file, ✓ on the one running and its countdown beside it.
PanelPage sleepTimerPage(AppLocalizations l10n) => PanelPage(
  title: l10n.panelSleepTimer,
  builder: (_) => const SleepTimerPage(),
);

class SleepTimerPage extends ConsumerWidget {
  const SleepTimerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final timer = ref.watch(sleepTimerProvider);
    final notifier = ref.read(sleepTimerProvider.notifier);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PanelRow(
          label: l10n.panelOff,
          selected: !timer.active,
          onTap: () => unawaited(notifier.cancel()),
        ),
        for (final minutes in sleepTimerMinutes)
          PanelRow(
            label: l10n.panelSleepMinutes('$minutes'),
            selected: timer.minutes == minutes,
            value: timer.minutes == minutes
                ? formatPlaybackTime(timer.remaining)
                : null,
            onTap: () => unawaited(notifier.start(minutes)),
          ),
        PanelRow(
          label: l10n.panelSleepEndOfFile,
          selected: timer.mode == SleepMode.endOfFile,
          onTap: () => unawaited(notifier.startEndOfFile()),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            LumeSpacing.md,
            LumeSpacing.sm,
            LumeSpacing.md,
            LumeSpacing.sm,
          ),
          child: Text(
            l10n.panelSleepHint,
            style: LumeType.caption.copyWith(color: context.lume.textTertiary),
          ),
        ),
      ],
    );
  }
}
