import 'package:go_router/go_router.dart';
import 'package:lume/core/shell/nav_history.dart';
import 'package:lume/core/theme/lume_icons.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/core/widgets/page_frame.dart';
import 'package:lume/features/settings/presentation/about_section.dart';
import 'package:lume/features/settings/presentation/accounts_section.dart';
import 'package:lume/features/settings/presentation/appearance_section.dart';
import 'package:lume/features/settings/presentation/audio_section.dart';
import 'package:lume/features/settings/presentation/library_section.dart';
import 'package:lume/features/settings/presentation/music_section.dart';
import 'package:lume/features/settings/presentation/playback_section.dart';
import 'package:lume/features/settings/presentation/settings_tiles.dart';
import 'package:lume/features/settings/presentation/subtitle_look_block.dart';
import 'package:lume/features/settings/presentation/subtitles_section.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// The Settings sections, in list order (D-08). Each has its own address,
/// `/settings/<name>`, so search and links can open it. UX-11 merged nine
/// thin sections into six: General went into Playback, Music into Audio &
/// music, About into Appearance & about.
enum SettingsPage {
  playback,
  subtitles,
  audio,
  library,
  accounts,
  appearance;

  /// The section's address.
  String get path => '/settings/$name';

  /// Old section names and where their settings live now.
  static const _moved = {
    'general': playback,
    'music': audio,
    'about': appearance,
  };

  /// The section named [name] (old names lead to where their settings
  /// went), or Playback for anything unknown.
  static SettingsPage from(String? name) =>
      values.where((p) => p.name == name).firstOrNull ??
      _moved[name] ??
      playback;

  /// The section's name as the list shows it.
  String label(AppLocalizations l10n) => switch (this) {
    playback => l10n.settingsPlayback,
    subtitles => l10n.settingsSubtitles,
    audio => l10n.settingsAudioMusic,
    library => l10n.settingsLibrary,
    accounts => l10n.settingsAccounts,
    appearance => l10n.settingsAppearanceAbout,
  };

  IconData get icon => switch (this) {
    playback => LumeIcons.circlePlay,
    subtitles => LumeIcons.captions,
    audio => LumeIcons.volume2,
    library => LumeIcons.libraryBig,
    accounts => LumeIcons.keyRound,
    appearance => LumeIcons.palette,
  };
}

/// Settings (docs/07, D-08): the section list on the left, the open
/// section on the right, left-aligned and at most
/// [LumeSettings.contentMaxWidth] wide.
class SettingsScreen extends StatelessWidget {
  /// Creates the Settings screen showing [page].
  const SettingsScreen({this.page = SettingsPage.playback, super.key});

  /// The open section.
  final SettingsPage page;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Padding(
        padding: LumeLayout.pagePadding,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: LumeSettings.listWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(title: l10n.navSettings),
                  const SizedBox(height: LumeLayout.headerGap),
                  Expanded(
                    child: ListView(
                      children: [
                        for (final item in SettingsPage.values)
                          _SectionItem(page: item, selected: item == page),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: LumeSpacing.xxl),
            VerticalDivider(width: 1, color: context.lume.divider),
            const SizedBox(width: LumeSpacing.xxl),
            Expanded(
              child: Align(
                alignment: Alignment.topLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: LumeSettings.contentMaxWidth,
                  ),
                  child: PageStorage(
                    bucket: navPageStorage,
                    child: SingleChildScrollView(
                      key: PageStorageKey('settings-${page.name}'),
                      padding: const EdgeInsets.only(bottom: LumeLayout.gutter),
                      child: _content(page),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _content(SettingsPage page) => switch (page) {
    SettingsPage.playback => const PlaybackSettingsSection(),
    SettingsPage.subtitles => const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [SubtitleSettingsSection(), SubtitleLookBlock()],
    ),
    SettingsPage.audio => const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [AudioSettingsSection(), MusicSettingsSection()],
    ),
    SettingsPage.library => const LibrarySettingsSection(),
    SettingsPage.accounts => const AccountsSettingsSection(),
    SettingsPage.appearance => const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [AppearanceSettingsSection(), AboutSettingsSection()],
    ),
  };
}

/// One row of the section list: icon and name, with the sidebar's edge
/// bar and fill when open.
class _SectionItem extends StatelessWidget {
  const _SectionItem({required this.page, required this.selected});

  final SettingsPage page;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final palette = context.lume;
    final l10n = AppLocalizations.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: FocusRing(
        child: Material(
          color: selected ? palette.tile : const Color(0x00000000),
          borderRadius: BorderRadius.circular(LumeRadius.sm),
          child: InkWell(
            key: Key('settings-section-${page.name}'),
            borderRadius: BorderRadius.circular(LumeRadius.sm),
            onTap: selected ? null : () => context.go(page.path),
            child: SizedBox(
              height: LumeSidebar.item,
              child: Row(
                children: [
                  SizedBox(
                    width: LumeSidebar.edgeBarWidth,
                    height: LumeSidebar.edgeBarHeight,
                    child: selected
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: palette.accent,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: LumeSpacing.sm),
                  Icon(
                    page.icon,
                    size: 16,
                    color: selected
                        ? palette.textPrimary
                        : palette.textSecondary,
                  ),
                  const SizedBox(width: LumeSpacing.md),
                  Expanded(
                    child: Text(
                      page.label(l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: (selected ? LumeType.bodyStrong : LumeType.body)
                          .copyWith(
                            color: selected
                                ? palette.textPrimary
                                : palette.textSecondary,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Settings → Accounts: the OpenSubtitles sign-in.
class AccountsSettingsSection extends StatelessWidget {
  const AccountsSettingsSection({super.key});

  @override
  Widget build(BuildContext context) => SettingsSection(
    title: AppLocalizations.of(context).settingsAccounts,
    children: const [OpenSubtitlesAccountCard()],
  );
}
