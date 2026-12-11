# Phase 0 — Foundations

## P0-01 — Scaffold
```
Task P0-01, branch p0/01-scaffold.
Read AGENTS.md, docs/README.md, docs/02-ARCHITECTURE.md.
Create the Flutter app "lume" (org io.github.<org>) with ONLY linux, windows, macos platforms.
- Folder structure exactly as docs/02 (empty files with a TODO header are fine).
- Add very_good_analysis (or flutter_lints strict) and fix all warnings.
- Bundle the Inter font (OFL) under assets/fonts and register it.
- Add l10n setup with lib/l10n/app_en.arb.
- main.dart shows a blank dark window titled "Lume".
Done when: flutter run -d linux --release shows the window; analyze clean.
```

## P0-02 — Tokens, theme, app shell
```
Task P0-02, branch p0/02-theme-shell.
Read docs/06-DESIGN-SPEC.md (Tokens) and docs/07-SCREENS-AND-FLOWS.md (Navigation map).
- Implement lib/core/theme/tokens.dart with every token in 06 (color, type, spacing,
  radius, motion, elevation) and theme.dart (dark ThemeData using them).
- Add go_router with routes: /home, /music, /settings, /player (no rail on /player).
- App shell: left rail (Home, Music, Settings) with lucide icons; placeholder screens.
- Add a widget test that the shell renders and navigates.
Done when: shell matches 06 colors/typography; no hard-coded colors anywhere.
```

## P0-03 — CI
```
Task P0-03, branch p0/03-ci.
Read docs/09-BUILD-RELEASE.md (CI section).
Create .github/workflows/ci.yml: on PR and push to main.
- analyze-test job on ubuntu-22.04: install libmpv-dev + linux build deps, flutter stable
  (cache), pub get, dart format --set-exit-if-changed, flutter analyze, flutter test.
- build jobs: linux (ubuntu-22.04), windows (windows-latest), macos (macos-14), each
  `flutter build <os> --release`, upload the bundle as an artifact.
Done when: workflow YAML is valid (actionlint) and explained in the PR description.
```

## P0-04 — Engine spike (most important task in Phase 0)
```
Task P0-04, branch p0/04-engine-spike.
Read docs/04-PLAYER-ENGINE.md, especially every item marked [verify P0].
Add media_kit, media_kit_video, media_kit_libs_video. Initialize in main.dart.
Build a throwaway /spike route (debug builds only) that:
- opens a file from a path text field, shows Video widget, play/pause, seek
- buttons that set via NativePlayer.setProperty: volume-max=600 + volume=300,
  brightness/contrast/saturation/hue, panscan/keepaspect, sub-delay, sub-add, af equalizer
- dumps the mpv `track-list` property as JSON on screen
Create tools/make_test_media.sh per docs/10 (multi.mkv, offset.srt, pgs.mkv, album/*.flac)
and use multi.mkv for testing.
Then UPDATE docs/04: replace each [verify P0] with the result on Linux
(works / fallback used / how), and list what still needs a Windows/macOS check.
Done when: docs/04 has no unresolved [verify P0] for Linux; spike route works.
```

## P0-05 — Database, settings, errors
```
Task P0-05, branch p0/05-db-settings.
Read docs/03-DATA-MODEL.md and docs/02 (Errors, Persistence locations).
- lib/core/result.dart (Result<T, LumeError>) and errors.dart (LumeError + codes in 02).
- drift database v1 with ALL tables in 03, DAOs per area, opened at <appSupport>/lume.db.
- SettingsService: typed getters/setters for every key in 03 with defaults; Riverpod provider.
- Logging to <appSupport>/logs/lume.log (rotating 5×1MB).
- Tests: schema creates, settings defaults, settings round-trip.
Done when: tests green; app starts and creates lume.db.
```
