import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/features/settings/application/opensubtitles_account.dart';
import 'package:lume/features/settings/presentation/accounts_section.dart'
    show keyErrorText;
import 'package:lume/features/video_player/application/online_subtitles.dart';
import 'package:lume/features/video_player/presentation/panel/floating_panel.dart';
import 'package:lume/features/video_player/presentation/panel/online_subtitles_page.dart'
    show PanelSearchField;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Add an OpenSubtitles API key without leaving the video (UX-04): the
/// same key as Settings > Accounts > Use my own API key. After a save the
/// page closes and the video's online search runs again.
PanelPage apiKeyPage(AppLocalizations l10n) =>
    PanelPage(title: l10n.panelAddKeyTitle, builder: (_) => const ApiKeyPage());

class ApiKeyPage extends ConsumerStatefulWidget {
  const ApiKeyPage({super.key});

  @override
  ConsumerState<ApiKeyPage> createState() => _ApiKeyPageState();
}

class _ApiKeyPageState extends ConsumerState<ApiKeyPage> {
  final _key = TextEditingController();
  final _focus = FocusNode();
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // The Add key row still holds focus, so ask once the page is built:
    // the field is ready for a paste.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _focus.dispose();
    _key.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || _key.text.trim().isEmpty) return;
    final l10n = AppLocalizations.of(context);
    final navigator = PanelNavigator.of(context);
    final online = ref.read(onlineSubtitlesProvider.notifier);
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await ref
        .read(osAccountControllerProvider.notifier)
        .saveKey(_key.text.trim());
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = keyErrorText(l10n, error);
      });
      return;
    }
    navigator.pop();
    unawaited(online.search(refresh: true));
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the account alive while a save waits on it.
    ref.watch(osAccountControllerProvider);
    final l10n = AppLocalizations.of(context);
    final error = _error;
    final canSave = !_saving && _key.text.trim().isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.osKeyHelp,
          style: LumeType.caption.copyWith(color: context.lume.textSecondary),
        ),
        const SizedBox(height: LumeSpacing.md),
        PanelSearchField(
          key: const ValueKey('panel-api-key'),
          controller: _key,
          hint: l10n.osKeyHint,
          icon: LumeIcons.keyRound,
          obscure: true,
          focusNode: _focus,
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => unawaited(_save()),
        ),
        if (error != null) ...[
          const SizedBox(height: LumeSpacing.sm),
          Text(
            error,
            key: const ValueKey('panel-api-key-error'),
            style: LumeType.caption.copyWith(color: context.lume.warning),
          ),
        ],
        const SizedBox(height: LumeSpacing.md),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          // A fresh button when it turns on: one that was off under a
          // resting pointer kept a dark hover that hid its label.
          child: KeyedSubtree(
            key: ValueKey(canSave),
            child: FilledButton(
              key: const ValueKey('panel-api-key-save'),
              onPressed: canSave ? () => unawaited(_save()) : null,
              child: Text(l10n.osSaveKey),
            ),
          ),
        ),
      ],
    );
  }
}
