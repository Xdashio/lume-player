import 'dart:async';

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/db/database.dart' show Track;
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/now_playing/application/lyrics.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/lrc.dart';
import 'package:lume/services/lyrics_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:material_ui/material_ui.dart';

/// The Lyrics tab of Now Playing (docs/07): synced lines that follow the
/// song, plain text, "Instrumental", or "No lyrics found" with Retry.
class LyricsTab extends ConsumerWidget {
  const LyricsTab({required this.track, this.stage = false, super.key});

  final Track track;

  /// On the Now Playing stage (D-16): large lines ([LumeType.lyric]) on the
  /// tabs' left edge. The right panel keeps the smaller size.
  final bool stage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lyrics = ref.watch(songLyricsProvider(track));
    void retry() =>
        unawaited(ref.read(songLyricsProvider(track).notifier).retry());

    return switch (lyrics) {
      AsyncData(:final value) => switch (value.kind) {
        LyricsKind.synced => SyncedLyrics(
          key: ValueKey(track.id),
          lines: value.lines,
          credit: _credit(l10n, value.source),
          stage: stage,
        ),
        LyricsKind.plain => _PlainLyrics(
          text: value.plain ?? '',
          credit: _credit(l10n, value.source),
          stage: stage,
        ),
        LyricsKind.instrumental => _Message(
          icon: LumeIcons.music,
          title: l10n.lyricsInstrumental,
          body: l10n.lyricsInstrumentalHint,
        ),
        LyricsKind.none => _Message(
          icon: LumeIcons.lyrics,
          title: l10n.lyricsNone,
          body: value.offline ? l10n.lyricsOffline : l10n.lyricsNoneHint,
          onRetry: retry,
        ),
      },
      AsyncError() => _Message(
        icon: LumeIcons.lyrics,
        title: l10n.lyricsNone,
        body: l10n.lyricsOffline,
        onRetry: retry,
      ),
      _ => _Loading(label: l10n.lyricsLoading),
    };
  }
}

/// Left inset of the lyrics: on the stage, level with the tab names.
double _lyricsInset({required bool stage}) =>
    stage ? LumeSpacing.md : LumeSpacing.xl;

String? _credit(AppLocalizations l10n, LyricsSource source) => switch (source) {
  LyricsSource.embedded => l10n.lyricsFromEmbedded,
  LyricsSource.lrcFile => l10n.lyricsFromFile,
  LyricsSource.lrclib => l10n.lyricsFromLrclib,
  LyricsSource.none => null,
};

/// Where the song is now, as the mini bar shows it: while a video holds
/// the player, or until the reopened song gets back to its place, that
/// place.
Duration _songPosition(WidgetRef ref) {
  final loaded = ref.watch(musicPlaybackProvider.select((m) => m.loaded));
  final resumeAt = ref.watch(musicPlaybackProvider.select((m) => m.resumeAt));
  if (!loaded) return resumeAt ?? Duration.zero;
  return resumeAt ??
      ref.watch(playerControllerProvider.select((p) => p.position));
}

/// Synced lyrics: the line being sung is bright and a little larger, the
/// rest dimmer. The list keeps that line in view on its own, but stops for
/// [manualScrollPause] after the user scrolls it. A click on a line plays
/// the song from there.
class SyncedLyrics extends ConsumerStatefulWidget {
  const SyncedLyrics({
    required this.lines,
    this.credit,
    this.stage = false,
    super.key,
  });

  final List<LyricLine> lines;

  /// Large lines on the Now Playing stage (D-16).
  final bool stage;

  /// Where the lyrics came from, shown small under the last line.
  final String? credit;

  /// How long auto-scroll waits after the user scrolls the lyrics.
  static const manualScrollPause = Duration(seconds: 4);

  /// Where the current line sits in the view: a bit above the middle.
  static const lineAlignment = 0.35;

  @override
  ConsumerState<SyncedLyrics> createState() => _SyncedLyricsState();
}

class _SyncedLyricsState extends ConsumerState<SyncedLyrics> {
  final _scroll = ScrollController();
  late List<GlobalKey> _keys = _keysFor(widget.lines);
  int _shown = -2;
  bool _autoScrolling = false;
  Timer? _pause;

  static List<GlobalKey> _keysFor(List<LyricLine> lines) =>
      List.generate(lines.length, (_) => GlobalKey());

  @override
  void didUpdateWidget(SyncedLyrics old) {
    super.didUpdateWidget(old);
    if (!identical(old.lines, widget.lines)) {
      _keys = _keysFor(widget.lines);
      _shown = -2;
    }
  }

  @override
  void dispose() {
    _pause?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  /// Brings line [index] to [SyncedLyrics.lineAlignment]; before the first
  /// line, back to the top. Only this list scrolls, never the page around
  /// it.
  Future<void> _follow(int index, {bool animate = true}) async {
    if (!_scroll.hasClients || _pause != null) return;
    double target;
    if (index < 0) {
      target = 0;
    } else {
      final box = _keys[index].currentContext?.findRenderObject();
      if (box == null) return;
      final viewport = RenderAbstractViewport.maybeOf(box);
      if (viewport == null) return;
      target = viewport
          .getOffsetToReveal(box, SyncedLyrics.lineAlignment)
          .offset;
    }
    final position = _scroll.position;
    target = target.clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((target - position.pixels).abs() < 0.5) return;
    final duration = LumeMotion.durationOf(context, LumeMotion.slow);
    _autoScrolling = true;
    try {
      if (!animate || duration == Duration.zero) {
        _scroll.jumpTo(target);
      } else {
        await _scroll.animateTo(
          target,
          duration: duration,
          curve: LumeMotion.baseCurve,
        );
      }
    } finally {
      _autoScrolling = false;
    }
  }

  bool _onScroll(UserScrollNotification note) {
    if (_autoScrolling || note.direction == ScrollDirection.idle) {
      return false;
    }
    _pause?.cancel();
    _pause = Timer(SyncedLyrics.manualScrollPause, () {
      if (!mounted) return;
      _pause = null;
      unawaited(_follow(_shown));
    });
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    final index = lineAt(lines, _songPosition(ref));
    if (index != _shown) {
      final first = _shown == -2;
      _shown = index;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_follow(index, animate: !first));
      });
    }
    final seek = ref.read(musicPlaybackProvider.notifier).seek;
    final credit = widget.credit;

    return LayoutBuilder(
      builder: (context, box) {
        // Room above the first line and below the last, so each can reach
        // the reading spot.
        final top = box.maxHeight * SyncedLyrics.lineAlignment;
        final bottom = box.maxHeight * (1 - SyncedLyrics.lineAlignment);
        return NotificationListener<UserScrollNotification>(
          onNotification: _onScroll,
          child: SingleChildScrollView(
            controller: _scroll,
            padding: EdgeInsets.fromLTRB(
              _lyricsInset(stage: widget.stage),
              top,
              LumeSpacing.xl,
              bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < lines.length; i++)
                  _LyricLineView(
                    key: _keys[i],
                    line: lines[i],
                    current: i == index,
                    stage: widget.stage,
                    onTap: () => unawaited(seek(lines[i].time)),
                  ),
                if (credit != null) ...[
                  const SizedBox(height: LumeSpacing.xl),
                  _Credit(credit),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _LyricLineView extends StatelessWidget {
  const _LyricLineView({
    required this.line,
    required this.current,
    required this.onTap,
    this.stage = false,
    super.key,
  });

  final LyricLine line;
  final bool current;
  final VoidCallback onTap;
  final bool stage;

  /// How much the line being sung grows (docs/07).
  static const currentScale = 1.05;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final duration = LumeMotion.durationOf(context, LumeMotion.base);
    // A line without words marks a pause in the song.
    final text = line.text.isEmpty ? '♪' : line.text;
    return Semantics(
      button: true,
      selected: current,
      hint: l10n.lyricsLineHint,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: LumeSpacing.sm),
            child: AnimatedScale(
              scale: current ? currentScale : 1,
              alignment: Alignment.centerLeft,
              duration: duration,
              curve: LumeMotion.baseCurve,
              child: AnimatedDefaultTextStyle(
                duration: duration,
                curve: LumeMotion.baseCurve,
                style: (stage ? LumeType.lyric : LumeType.titleL).copyWith(
                  color: current
                      ? context.lume.textPrimary
                      : context.lume.textSecondary,
                  fontWeight: stage && current ? FontWeight.w800 : null,
                  height: 1.3,
                ),
                child: Text(text),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PlainLyrics extends StatelessWidget {
  const _PlainLyrics({required this.text, this.credit, this.stage = false});

  final String text;
  final String? credit;
  final bool stage;

  @override
  Widget build(BuildContext context) {
    final credit = this.credit;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        _lyricsInset(stage: stage),
        LumeSpacing.xl,
        LumeSpacing.xl,
        LumeSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            text.trim(),
            style: (stage ? LumeType.titleL : LumeType.title).copyWith(
              color: context.lume.textPrimary,
              height: 1.6,
            ),
          ),
          if (credit != null) ...[
            const SizedBox(height: LumeSpacing.xl),
            _Credit(credit),
          ],
        ],
      ),
    );
  }
}

class _Credit extends StatelessWidget {
  const _Credit(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: LumeType.mono.copyWith(color: context.lume.textTertiary),
  );
}

class _Loading extends StatelessWidget {
  const _Loading({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.lume.textSecondary,
          ),
        ),
        const SizedBox(height: LumeSpacing.md),
        Text(
          label,
          style: LumeType.body.copyWith(color: context.lume.textSecondary),
        ),
      ],
    ),
  );
}

/// A centred icon, title and line of help, with Retry when [onRetry] is
/// set.
class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.body,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String body;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final retry = onRetry;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(LumeSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 32, color: context.lume.textTertiary),
            const SizedBox(height: LumeSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: LumeType.title.copyWith(color: context.lume.textPrimary),
            ),
            const SizedBox(height: LumeSpacing.xs),
            Text(
              body,
              textAlign: TextAlign.center,
              style: LumeType.body.copyWith(color: context.lume.textSecondary),
            ),
            if (retry != null) ...[
              const SizedBox(height: LumeSpacing.lg),
              OutlinedButton.icon(
                onPressed: retry,
                icon: const Icon(LumeIcons.refreshCw, size: 16),
                label: Text(l10n.lyricsRetry),
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.lume.textPrimary,
                  side: BorderSide(color: context.lume.panelBorder),
                  minimumSize: const Size(0, LumeSizes.minHit),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
