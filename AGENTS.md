# AGENTS.md — rules for coding agents working on Lume

Lume is an open-source desktop video + music player for Linux, Windows and macOS,
built with Flutter + media_kit (libmpv). Read `docs/README.md` before any task.

## Golden rules
1. **Docs are the source of truth.** If code and docs disagree, stop and ask. If a task
   changes a decision, update the relevant doc in the same change.
2. **One task = one branch = one focused change.** Don't touch unrelated files.
3. **Never hand-roll media code.** Playback, decoding, subtitles rendering and A/V sync
   belong to libmpv via media_kit. Raw mpv properties go through `PlayerService` only.
4. **No backend in v1.** Lume is local-first. The only network calls are OpenSubtitles
   and LRCLIB (see `docs/05-INTEGRATIONS.md`). Do not add servers, analytics or telemetry.
5. **Out of scope for v1:** quality/server selectors, Watch Party, casting, Android/iOS,
   streaming URLs beyond direct file paths. Do not build them. (Light/dark following
   the system is built in P8-07, see `docs/adr/0005-system-theme.md`: widgets read
   colors from `context.lume`, not `LumeColors`, and the video player stays dark.)

## Stack (do not swap without an ADR)
Flutter (stable) · Dart 3 · media_kit + media_kit_video + media_kit_libs_video ·
Riverpod (code-gen) · freezed · go_router · drift (SQLite) · window_manager · file_selector ·
desktop_drop · audio_metadata_reader · dio · flutter_secure_storage ·
flutter_media_session (Windows/macOS) · anni_mpris_service (Linux) · Phosphor icons (bundled font) ·
mocktail (tests). Bundled tools: alass-cli, ffmpeg, ffprobe.

## Code conventions
- Feature-first folders under `lib/features/<feature>/{data,application,presentation}`.
- Widgets never call services directly; they read Riverpod providers/controllers.
- Design tokens only from `lib/core/theme/tokens.dart` — no hard-coded colors or sizes.
- All user-facing strings in `lib/l10n/app_en.arb`.
- Heavy work (library scan, hashing, lyrics parsing) runs in an isolate.
- Errors: services return `Result<T, LumeError>`; UI shows toasts, never raw exceptions.
- `dart format` + `flutter analyze` must be clean. Add tests for every service and controller.

## Definition of done for any task
- Acceptance criteria in the task are met and demonstrated.
- `flutter analyze` clean, `flutter test` green.
- Runs on Linux in `--release`. Mention anything not verified on Windows/macOS.
- Docs updated if behavior or decisions changed.
