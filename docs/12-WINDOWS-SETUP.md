# 12 — Windows contributor setup

Lume is **one codebase** for Linux, Windows and macOS. There is no separate "Windows
version" or long-lived `windows` branch. A Windows contributor builds the same app, checks
it on Windows, and owns the Windows-only parts listed below.

## 1. Install (once)
| Tool | Notes |
|------|-------|
| Git for Windows | Includes Git Bash, which runs `tools/*.sh` |
| Flutter (stable) | Add `flutter\bin` to PATH, then run `flutter config --enable-windows-desktop` |
| Visual Studio 2022 (Community) | Workload **"Desktop development with C++"**. This is not VS Code. |
| Developer Mode | Settings → System → For developers → On (plugins need symlinks) |
| ffmpeg | On PATH; used by `tools/make_test_media.sh` |
| An AI agent (Claude Code / opencode) | Optional, same prompt pack as everyone |

You do not need to install libmpv yourself: `media_kit_libs_video` bundles it on Windows at
build time, so the first build needs internet. Inno Setup 6 is needed only for task P9-03.

Check: `flutter doctor` shows Windows ✓ and Visual Studio ✓.

## 2. First run
```bash
git clone https://github.com/Xdashio/lume-player && cd lume-player
flutter pub get
dart run build_runner build -d
bash tools/make_test_media.sh          # in Git Bash
flutter run -d windows                 # debug: open the /spike route
```
OpenSubtitles key for local runs: `flutter run -d windows --dart-define=OS_API_KEY=...`
(ask the maintainer; never commit it).

## 3. What the Windows contributor owns
| When | Task | Output |
|------|------|--------|
| After P0-04 lands | Re-run the engine spike on Windows | Windows result for every `[verify P0]` item in docs/04 |
| P0-03 onward | Keep the `build-windows` CI job green | |
| Every phase | Windows pass on each merged phase: run docs/10's manual checklist on Windows | Issues tagged `windows` |
| P6-06 | Windows media keys / SMTC via `flutter_media_session` | |
| P9-01 | `.ico` icon and Windows runner metadata | |
| P9-03 | Inno Setup installer and portable zip | `Lume-Setup-x64.exe` |

## 4. How we work together
- Claim a task by opening or assigning its GitHub issue **before** running its prompt.
  Two agents must never run the same prompt.
- One task = one branch (`p6/06-media-session`) = one PR. The other person reviews it.
- Shared prompts live in `prompts/`; the rules in `AGENTS.md` apply to everyone.
- Write Windows-specific code behind `Platform.isWindows` in the relevant service.
  Never fork a widget per OS.
