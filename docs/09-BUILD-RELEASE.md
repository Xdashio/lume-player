# 09 — Build, CI, packaging & licensing

## Dev setup
Linux dev box: Flutter stable, `clang`, `cmake`, `ninja-build`, `pkg-config`,
`libgtk-3-dev`, **`libmpv-dev`**, `libsecret-1-dev` (secure storage), `mpv`, `libegl1`, `libgl1`, `libgles2`,
`mesa-va-drivers` (plus `i965-va-driver` / `intel-media-va-driver` for Intel VA-API),
and Rust (for `alass-cli`). Run `flutter doctor -v`.
Always judge performance in `flutter run --release`.

Build-time secrets via `--dart-define`:
| Name | Use |
|------|-----|
| `OS_API_KEY` | OpenSubtitles consumer key (CI secret; empty locally = feature asks user for key). Build with `flutter build <os> --release --dart-define=OS_API_KEY=$OS_API_KEY`. A key the user saves in Settings → Accounts overrides it. |

## Git workflow
- `main` is always releasable. Branch per task: `p1/03-player-service`.
- Conventional commits: `feat:`, `fix:`, `docs:`, `chore:`, `test:`, `ci:`.
- PR must pass CI; squash merge.
- Releases: tag `vX.Y.Z` (semver) → release workflow.

## CI (GitHub Actions)
**`ci.yml`** — on PR + push to main:
| Job | Runner | Steps |
|-----|--------|-------|
| analyze-test | ubuntu-22.04 | install libmpv-dev libsecret-1-dev · `flutter pub get` · `dart format --set-exit-if-changed .` · `flutter analyze` · `flutter test` |
| build-linux | ubuntu-22.04 | `flutter build linux --release` |
| build-windows | windows-latest | `flutter build windows --release` |
| build-macos | macos-14 | `flutter build macos --release` |

Flutter cannot cross-compile desktop: each OS builds on its own runner.

**`release.yml`** — on tag `v*`: build all 3 → fetch tools → package → upload to a draft GitHub Release with SHA256 sums.

## Bundled tools (`tools/fetch_tools.dart`)
Downloads pinned versions per OS into `build/.../tools/`:
- `alass-cli` (GPL-3.0) — from alass GitHub releases (Linux/Windows); macOS: build from source in CI (`cargo install alass-cli`).
- `ffmpeg` + `ffprobe` (LGPL build preferred) — pinned static builds.
Verify checksums. `SyncService` resolves tools relative to the executable; dev
fallback = `PATH`.

## Packaging
| OS | Artifact | Tool | Notes |
|----|----------|------|-------|
| Linux | `.AppImage` | appimagetool / linuxdeploy | **must bundle libmpv** + deps |
| Linux | `.deb` | flutter_distributor or dpkg-deb | depends on `libmpv2` |
| Linux | Flatpak (v1.1) | flatpak-builder | Flathub submission later |
| Windows | `Lume-Setup-x64.exe` | Inno Setup | + portable `.zip`; file associations optional in installer |
| macOS | `Lume.dmg` (universal) | create-dmg | signing + notarization need an Apple Developer account |

media_kit bundles libmpv on Windows and macOS via `media_kit_libs_video`; on Linux
it uses the system libmpv, hence bundling in the AppImage.

### Signing
- **macOS:** unsigned builds are blocked by Gatekeeper ("right-click → Open"). Plan:
  ship unsigned v1.0 with instructions; sign + notarize when an Apple Developer account exists.
- **Windows:** unsigned → SmartScreen warning. Optional later: code-signing certificate or SignPath (free for OSS).
- **Linux:** publish SHA256 sums.

## File associations
Video: mkv, mp4, m4v, avi, mov, webm, wmv, flv, ts, m2ts, mpg.
Audio: mp3, flac, m4a, ogg, opus, wav, aiff.
Subtitles (open with video only): srt, ass, ssa, vtt, sub.
- Linux: `.desktop` file `MimeType=` list.
- Windows: Inno Setup registry entries (opt-in checkbox).
- macOS: `CFBundleDocumentTypes` in `Info.plist`.

## Licensing (Lume = GPL-3.0-or-later, ADR 0004)
| Component | License | How we comply |
|-----------|---------|---------------|
| libmpv (via media_kit libs) | GPL-2.0+/LGPL-2.1+ | compatible with GPL-3 |
| FFmpeg (inside libmpv + bundled CLI) | LGPL/GPL by build | compatible; link sources in notices |
| alass-cli | GPL-3.0 | separate executable; include license + source link |
| Flutter / Dart packages | BSD/MIT/Apache | `showLicensePage` lists them |
| Inter font | OFL-1.1 | include `OFL.txt` |

Ship `THIRD_PARTY_NOTICES.md` in every package and show it in Settings → About.

**Codec patents:** Lume decodes H.264/HEVC/AAC via FFmpeg like VLC/mpv. Not legal
advice — if anyone distributes commercially, review patent licensing.

**Content:** Lume plays local files only. No piracy sources, no DRM circumvention.

## Repo files to add at setup
`LICENSE` (GPL-3.0 via GitHub picker) · `README.md` · `CONTRIBUTING.md` ·
`CODE_OF_CONDUCT.md` (Contributor Covenant) · `SECURITY.md` ·
`.github/ISSUE_TEMPLATE/{bug,feature}.yml` · `.github/pull_request_template.md` ·
`THIRD_PARTY_NOTICES.md` · `.gitignore` (Flutter).
