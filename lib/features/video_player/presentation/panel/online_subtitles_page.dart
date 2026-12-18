import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/filename_parser.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/toast.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:lume/features/video_player/application/online_subtitles.dart';
import 'package:lume/features/video_player/presentation/panel/api_key_page.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/panel_row.dart';
import 'package:lume/features/video_player/presentation/track_labels.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_state.dart';
import 'package:lume/services/settings_service.dart';
import 'package:lume/services/subtitle_service.dart';
import 'package:material_ui/material_ui.dart';

/// The OpenSubtitles file id of the track shown now, when it is a file
/// Lume downloaded (`<file_id>.<lang>.<ext>`).
int? shownOnlineFileId(PlayerState player) {
  if (!player.subtitlesVisible) return null;
  final id = player.selectedSubtitleId;
  final track = player.tracks.subtitle.where((t) => t.id == id).firstOrNull;
  final m = RegExp(r'^(\d+)\.[a-z]{2,3}\.(srt|ass|ssa|vtt|sub)$')
      .firstMatch(track?.title ?? '');
  return m == null ? null : int.parse(m[1]!);
}

/// Text for a failed online search or download.
String onlineErrorText(
  BuildContext context,
  LumeError error, {
  bool download = false,
}) {
  final l10n = AppLocalizations.of(context);
  switch (error.code) {
    case LumeErrorCode.network:
      return l10n.onlineOffline;
    case LumeErrorCode.missingApiKey:
      return l10n.onlineNeedsKey;
    case LumeErrorCode.unauthorized:
      return l10n.onlineSignInAgain;
    case LumeErrorCode.rateLimited:
      return l10n.onlineBusy;
    case LumeErrorCode.quotaExceeded:
      final reset = switch (error.cause) {
        OsQuota(:final resetTimeUtc?) => resetTimeUtc.toLocal(),
        _ => null,
      };
      if (reset == null) return l10n.onlineQuotaNoTime;
      final time = MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(reset),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
      );
      return l10n.onlineQuota(time);
    case _:
      return download ? l10n.onlineDownloadFailed : l10n.onlineFailed;
  }
}

/// Whether searching again could help after [error].
bool canRetry(LumeError error) => switch (error.code) {
  LumeErrorCode.missingApiKey || LumeErrorCode.unauthorized => false,
  _ => true,
};

/// The online part of the Subtitles page (docs/07): a caption, then the
/// languages with result counts, or what the search is doing.
class OnlineLanguagesSection extends ConsumerWidget {
  const OnlineLanguagesSection({this.filter = '', super.key});

  /// Only languages whose name contains this are listed.
  final String filter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final online = ref.watch(onlineSubtitlesProvider);
    final search = online.search;
    final error = online.error;
    if (online.path == null) return const SizedBox.shrink();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(
          height: LumeSpacing.lg,
          thickness: 1,
          color: context.lume.divider,
        ),
        PanelCaption(
          search == null || search.byHash
              ? l10n.onlineHeader
              : l10n.onlineHeaderByName,
        ),
        if (online.loading || (search == null && error == null))
          OnlineStatusRow(text: l10n.onlineSearching, loading: true)
        else if (error != null)
          OnlineErrorRow(
            error: error,
            onRetry: () => unawaited(
              ref.read(onlineSubtitlesProvider.notifier).search(refresh: true),
            ),
          )
        else if (search != null)
          OnlineLanguageList(search: search, filter: filter),
      ],
    );
  }
}

/// Languages of [search] as rows; tapping one opens its results.
class OnlineLanguageList extends ConsumerWidget {
  const OnlineLanguageList({
    required this.search,
    this.filter = '',
    this.pops = 1,
    super.key,
  });

  final OnlineSearch search;
  final String filter;

  /// Pages to go back after a download, to land on the Subtitles page.
  final int pops;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final preferred =
        ref.watch(appSettingsControllerProvider).value?.subsPreferredLangs ??
        const ['en'];
    final shownFile = shownOnlineFileId(ref.watch(playerControllerProvider));
    final query = filter.trim().toLowerCase();
    final languages = [
      for (final language in groupByLanguage(
        search.results,
        preferred: preferred,
      ))
        if (query.isEmpty ||
            onlineLanguageName(language.code).toLowerCase().contains(query))
          language,
    ];
    if (search.results.isEmpty) {
      return OnlineStatusRow(text: l10n.onlineNone);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final language in languages)
          PanelRow(
            label: onlineLanguageName(language.code),
            value: '${language.results.length}',
            selected: language.results.any((r) => r.fileId == shownFile),
            chevron: true,
            onTap: () =>
                PanelNavigator.of(context)
                    .push(onlineResultsPage(language, pops: pops)),
          ),
      ],
    );
  }
}

/// Small caption above a group of rows.
class PanelCaption extends StatelessWidget {
  const PanelCaption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: LumeSpacing.xs, bottom: LumeSpacing.xs),
    child: Text(
      text,
      style: LumeType.caption.copyWith(color: context.lume.textSecondary),
    ),
  );
}

/// A failed search: Retry when searching again could help, Add key when
/// there is no API key (opens [apiKeyPage], which searches again after a
/// key is saved, UX-04).
class OnlineErrorRow extends StatelessWidget {
  const OnlineErrorRow({required this.error, required this.onRetry, super.key});

  final LumeError error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (error.code == LumeErrorCode.missingApiKey) {
      return OnlineStatusRow(
        key: const ValueKey('online-add-key'),
        text: onlineErrorText(context, error),
        actionLabel: l10n.panelAddKey,
        onRetry: () => PanelNavigator.of(context).push(apiKeyPage(l10n)),
      );
    }
    return OnlineStatusRow(
      text: onlineErrorText(context, error),
      onRetry: canRetry(error) ? onRetry : null,
    );
  }
}

/// A row that says what the online search is doing, with Retry if useful.
class OnlineStatusRow extends StatelessWidget {
  const OnlineStatusRow({
    required this.text,
    this.loading = false,
    this.onRetry,
    this.actionLabel,
    super.key,
  });

  final String text;
  final bool loading;
  final VoidCallback? onRetry;

  /// The button's words; Retry when null.
  final String? actionLabel;

  @override
  Widget build(BuildContext context) {
    final onRetry = this.onRetry;
    return SizedBox(
      height: LumeSizes.panelRow,
      child: Row(
        children: [
          if (loading) ...[
            SizedBox.square(
              dimension: LumeSizes.panelRowIcon,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: context.lume.textSecondary,
              ),
            ),
            const SizedBox(width: LumeSpacing.md),
          ],
          Expanded(
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: LumeType.caption.copyWith(
                color: context.lume.textSecondary,
              ),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: context.lume.textPrimary,
                textStyle: LumeType.caption,
                minimumSize: const Size(LumeSizes.minHit, LumeSizes.minHit),
              ),
              child: Text(
                actionLabel ?? AppLocalizations.of(context).onlineRetry,
              ),
            ),
        ],
      ),
    );
  }
}

/// The results of one language (docs/07): release name, exact-match
/// badge and downloads. Tapping one downloads it, loads it and shows it.
PanelPage onlineResultsPage(OnlineLanguage language, {int pops = 1}) =>
    PanelPage(
      title: onlineLanguageName(language.code),
      builder: (_) => OnlineResultsPage(language: language, pops: pops),
    );

class OnlineResultsPage extends ConsumerStatefulWidget {
  const OnlineResultsPage({required this.language, this.pops = 1, super.key});

  final OnlineLanguage language;
  final int pops;

  @override
  ConsumerState<OnlineResultsPage> createState() => _OnlineResultsPageState();
}

class _OnlineResultsPageState extends ConsumerState<OnlineResultsPage> {
  int? _busy;

  Future<void> _download(OsSubtitle subtitle) async {
    if (_busy != null) return;
    setState(() => _busy = subtitle.fileId);
    final result = await ref
        .read(onlineSubtitlesProvider.notifier)
        .download(subtitle);
    if (!mounted) return;
    setState(() => _busy = null);
    final l10n = AppLocalizations.of(context);
    switch (result) {
      case Success(:final value):
        final remaining = value.remaining;
        unawaited(
          showToast(
            context,
            remaining == null
                ? l10n.onlineLoaded
                : l10n.onlineLoadedLeft(remaining < 0 ? 0 : remaining),
          ),
        );
        final navigator = PanelNavigator.of(context);
        for (var i = 0; i < widget.pops; i++) {
          navigator.pop();
        }
      case Failure(:final error):
        unawaited(
          showToast(context, onlineErrorText(context, error, download: true)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = shownOnlineFileId(ref.watch(playerControllerProvider));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final subtitle in widget.language.results)
          OnlineResultRow(
            subtitle: subtitle,
            busy: _busy == subtitle.fileId,
            selected: shown == subtitle.fileId,
            onTap: _busy == null ? () => unawaited(_download(subtitle)) : null,
          ),
      ],
    );
  }
}

/// One online result: release name over badges and download count.
class OnlineResultRow extends StatelessWidget {
  const OnlineResultRow({
    required this.subtitle,
    this.busy = false,
    this.selected = false,
    this.onTap,
    super.key,
  });

  final OsSubtitle subtitle;
  final bool busy;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Release names are dotted runs with no spaces; let them wrap at the
    // dots, dashes and underscores rather than mid-word.
    final name =
        (subtitle.release.isNotEmpty ? subtitle.release : subtitle.fileName)
            .replaceAllMapped(RegExp('[._-]'), (m) => '${m[0]}\u200B');
    final caption = LumeType.caption.copyWith(
      color: context.lume.textSecondary,
    );
    return Semantics(
      button: true,
      selected: selected,
      child: FocusRing(
        borderRadius: BorderRadius.circular(LumeRadius.sm),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          hoverColor: context.lume.controlHover,
          focusColor: context.lume.controlHover,
          splashFactory: NoSplash.splashFactory,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: LumeSpacing.sm),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: LumeType.body.copyWith(
                          color: context.lume.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          children: [
                            if (subtitle.hashMatch)
                              TextSpan(
                                text: '${l10n.onlineExactMatch} · ',
                                style: caption.copyWith(
                                  color: context.lume.accentHover,
                                ),
                              ),
                            if (subtitle.hearingImpaired)
                              TextSpan(
                                text: '${l10n.onlineHearingImpaired} · ',
                              ),
                            TextSpan(
                              text: l10n.onlineDownloads(
                                subtitle.downloadCount,
                              ),
                            ),
                          ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: LumeSpacing.sm),
                if (busy)
                  SizedBox.square(
                    dimension: LumeSizes.panelRowIcon,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.lume.accent,
                    ),
                  )
                else if (selected)
                  Icon(
                    LumeIcons.check,
                    size: LumeSizes.panelRowIcon,
                    color: context.lume.accent,
                  )
                else
                  Icon(
                    LumeIcons.download,
                    size: LumeSizes.panelRowIcon,
                    color: context.lume.textSecondary,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Search online (docs/07): look up subtitles by a typed title, for when
/// the automatic search found nothing or the wrong film.
PanelPage searchOnlinePage(AppLocalizations l10n) => PanelPage(
  title: l10n.panelSearchOnline,
  builder: (_) => const SearchOnlinePage(),
);

class SearchOnlinePage extends ConsumerStatefulWidget {
  const SearchOnlinePage({super.key});

  @override
  ConsumerState<SearchOnlinePage> createState() => _SearchOnlinePageState();
}

class _SearchOnlinePageState extends ConsumerState<SearchOnlinePage> {
  late final TextEditingController _text;
  final _focus = FocusNode(debugLabel: 'online-title');
  ParsedName? _parsed;
  bool _loading = false;
  OnlineSearch? _search;
  LumeError? _error;

  @override
  void initState() {
    super.initState();
    final media = ref.read(playerControllerProvider).media;
    _parsed = media == null ? null : parseFileName(media);
    _text = TextEditingController(text: _parsed?.title ?? '');
    // The row that opened this page still holds focus, so autofocus alone
    // doesn't move it; ask once the page is built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _run() async {
    final title = _text.text.trim();
    if (title.isEmpty || _loading) return;
    // Year, season and episode from the file name only fit its own title.
    final parsed = title == _parsed?.title ? _parsed : null;
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ref
        .read(subtitleServiceProvider)
        .searchTitle(
          title,
          year: parsed?.year,
          season: parsed?.season,
          episode: parsed?.episode,
        );
    if (!mounted) return;
    setState(() {
      _loading = false;
      switch (result) {
        case Success(:final value):
          _search = value;
        case Failure(:final error):
          _search = null;
          _error = error;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final search = _search;
    final error = _error;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: LumeSpacing.xs),
          child: PanelSearchField(
            key: const ValueKey('online-title'),
            controller: _text,
            focusNode: _focus,
            hint: l10n.onlineTitleHint,
            onSubmitted: (_) => unawaited(_run()),
            trailing: IconButton(
              onPressed: () => unawaited(_run()),
              tooltip: l10n.onlineSearch,
              icon: const Icon(LumeIcons.search),
              iconSize: LumeSizes.panelRowIcon,
              color: context.lume.textSecondary,
            ),
          ),
        ),
        if (_loading)
          OnlineStatusRow(text: l10n.onlineSearching, loading: true)
        else if (error != null)
          OnlineErrorRow(error: error, onRetry: () => unawaited(_run()))
        else if (search != null)
          OnlineLanguageList(search: search, pops: 2),
      ],
    );
  }
}

/// Text box in the panel's style (filled `tile`, radius sm).
class PanelSearchField extends StatelessWidget {
  const PanelSearchField({
    required this.controller,
    required this.hint,
    this.onChanged,
    this.onSubmitted,
    this.trailing,
    this.focusNode,
    this.icon = LumeIcons.search,
    this.obscure = false,
    super.key,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;

  /// Hides what is typed (an API key).
  final bool obscure;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? trailing;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    focusNode: focusNode,
    onChanged: onChanged,
    onSubmitted: onSubmitted,
    obscureText: obscure,
    autocorrect: !obscure,
    enableSuggestions: !obscure,
    style: LumeType.body.copyWith(color: context.lume.textPrimary),
    cursorColor: context.lume.accent,
    decoration: InputDecoration(
      isDense: true,
      hintText: hint,
      hintStyle: LumeType.body.copyWith(color: context.lume.textTertiary),
      prefixIcon: Icon(
        icon,
        size: LumeSizes.panelRowIcon,
        color: context.lume.textSecondary,
      ),
      suffixIcon: trailing,
      filled: true,
      fillColor: context.lume.tile,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: LumeSpacing.sm,
        vertical: LumeSpacing.sm,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(LumeRadius.sm),
        borderSide: BorderSide.none,
      ),
    ),
  );
}
