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
| test-windows | windows-latest | `flutter pub get` · `flutter test --exclude-tags golden` (goldens are made on Linux) |
| build-linux | ubuntu-22.04 | `flutter build linux --release` |
| build-windows | windows-latest | `flutter build windows --release` |
| build-macos | macos-14 | `flutter build macos --release` |

Flutter cannot cross-compile desktop: each OS builds on its own runner.

**`release.yml`** — on tag `v*`: build all 3 → fetch tools → package → upload to a draft GitHub Release with SHA256 sums.

## Bundled tools (`tools/fetch_tools.dart`)
Run after `flutter build <os>` (`--mode debug` for `flutter run`, `--out` for
any folder, `--target` for another OS):

    dart run tools/fetch_tools.dart

It downloads the pinned files below into `build/tools-cache/`, checks each
SHA-256 (a mismatch stops it before anything is placed), unpacks them and
puts them in the build's `tools/` folder with a `TOOLS.txt` notice (versions,
licences, sources, checksums):

| OS | Tools folder |
|---|---|
| Linux | `build/linux/<arch>/<mode>/bundle/tools/` |
| Windows | `build/windows/x64/runner/<Mode>/tools/` |
| macOS | `<app>.app/Contents/MacOS/tools/` |

Pinned versions (update the URLs, checksums and this table together):

| Tool | Version | Licence | Source |
|---|---|---|---|
| `alass-cli` | 2.0.0 | GPL-3.0 | alass GitHub release `v2.0.0`: `alass-linux64`, `alass-windows64.zip` (`alass-windows64/bin/alass-cli.exe`) |
| `alass-cli` (macOS, Linux arm64) | 2.0.0 | GPL-3.0 | no release binary: `cargo install alass-cli --version 2.0.0 --locked` (needs Rust; not checksummed) |
| `ffmpeg`, `ffprobe` | 6.1.1 | GPL-3.0 | ffmpeg-static GitHub release `b6.1.1`: `<tool>-<linux-x64, linux-arm64, win32-x64, darwin-x64, darwin-arm64>.gz` |

SHA-256 of each download is in `tools/fetch_tools.dart` (`manifest`).

The ffmpeg builds are GPL (`--enable-gpl --enable-version3`), which fits Lume's
GPL-3.0-or-later licence. An LGPL build is still preferred (ADR 0003), but no
LGPL build has a pinned release that stays up: BtbN/FFmpeg-Builds keeps only a
few days of autobuilds. The Windows alass zip also ships an older ffmpeg 4.2;
only `alass-cli.exe` is taken from it.

`ToolLocator` (`lib/services/tool_locator.dart`) finds each tool in
`<executable dir>/tools/` first, then on `PATH` (dev fallback; alass may be
named `alass-cli` or `alass` there). `alassEnvironment()` gives alass the
`ALASS_FFMPEG_PATH` / `ALASS_FFPROBE_PATH` it needs (docs/05). The app logs
where each tool was found at startup (`[tools]` lines in `lume.log`).

## Packaging
| OS | Artifact | Tool | Notes |
|----|----------|------|-------|
| Linux | `.AppImage` | appimagetool / linuxdeploy | **must bundle libmpv** + deps |
| Linux | `.deb` | dpkg-deb | **must bundle libmpv** + deps |
| Linux | Flatpak (v1.1) | flatpak-builder | Flathub submission later |
| Windows | `Lume-Setup-<version>-x64.exe` | Inno Setup 6 | + `Lume-<version>-x64-portable.zip`; file associations opt-in in installer |
| macOS | `Lume.dmg` (universal) | create-dmg | signing + notarization need an Apple Developer account |

media_kit bundles libmpv on Windows and macOS via `media_kit_libs_video`; on Linux
it links to the system libmpv, hence bundling it in the packages.

### Linux packages (`tools/package_linux.sh`, P9-02)
After `flutter build linux --release` and `dart run tools/fetch_tools.dart`:

    tools/package_linux.sh            # dist/lume_<version>_amd64.deb and dist/Lume-<version>-x86_64.AppImage
    tools/package_linux.sh deb        # or deb, appimage, appdir (AppDir only, for testing)

- **Both** carry the build machine's libmpv and every library `ldd` lists for it, except names
  in `linux/packaging/appimage-excludelist` (C runtime, graphics drivers, sound servers,
  GTK/GLib that Flutter takes from the system). The build links to libmpv by its soname:
  `libmpv.so.1` on Ubuntu 22.04, which 24.04 no longer has, so depending on the system's copy
  doesn't work. `patchelf` makes each copy look beside itself for its libraries, and the
  launcher sets `LIBMPV_LIBRARY_PATH`. Don't use `LD_LIBRARY_PATH` for this: child processes
  such as `xdg-open` would inherit it.
- **.deb:** the bundle in `/opt/lume`, the launcher `/usr/bin/lume`, the desktop entry, hicolor
  icons and AppStream data from `linux/packaging/`. `Depends` lists the system libraries the
  exclude list leaves out. On Ubuntu 24.04 name `libasound2t64` first: plain `libasound2` can
  bring in an OSS stand-in that Lume can't start with. `MAINTAINER` sets the control field.
- **AppImage:** the bundle in `usr/lib/lume`, with `AppRun` as the launcher. Packed by
  appimagetool 1.9.0 (pinned with its SHA-256; `APPIMAGETOOL` overrides), run with
  `APPIMAGE_EXTRACT_AND_RUN=1` so CI needs no FUSE. Build it on the oldest Ubuntu you
  support (22.04) so its glibc covers newer systems.
- Version comes from `pubspec.yaml` (`VERSION` overrides); output goes to `dist/` (`OUT`).

### Windows installer and zip (`tools/package_windows.ps1`, P9-03)
After `flutter build windows --release` and `dart run tools/fetch_tools.dart`, on Windows:

    pwsh tools/package_windows.ps1                 # dist\Lume-Setup-<version>-x64.exe and dist\Lume-<version>-x64-portable.zip
    pwsh tools/package_windows.ps1 -NoInstaller    # zip only

- Copies `msvcp140.dll`, `vcruntime140.dll`, `vcruntime140_1.dll` from System32 beside
  `lume.exe`, so Lume starts on a PC without the Visual C++ redistributable.
- **Installer** (`tools/package_windows.iss`, needs Inno Setup 6: `choco install innosetup`):
  installs per user by default (no admin prompt), all users on request; shows the GPL;
  Start menu entry, optional desktop icon. Keep the `AppId` GUID: upgrades and the
  uninstaller match on it.
- **File types** are an unticked task: it adds Lume to "Open with" for each type
  (`Lume.Video` / `Lume.Audio` ProgIDs). Windows leaves the default app to the user; the
  uninstaller removes the entries.
- **Portable zip:** the build in a `Lume` folder with `LICENSE.txt` and `THIRD_PARTY_NOTICES.md`.
  Settings and the library still live in `%APPDATA%`.
- Version comes from `pubspec.yaml` (`-Version` overrides).

### Signing
- **macOS:** unsigned builds are blocked by Gatekeeper ("right-click → Open"). Plan:
  ship unsigned v1.0 with instructions; sign + notarize when an Apple Developer account exists.
- **Windows:** unsigned → SmartScreen warning. Optional later: code-signing certificate or SignPath (free for OSS).
- **Linux:** publish SHA256 sums.

## Release workflow (`.github/workflows/release.yml`, P9-05)
Pushing a tag `vX.Y.Z` (it must match `version:` in `pubspec.yaml`) runs the tests, builds
and packages on each OS, and opens a **draft** GitHub release:

| Job | Runner | Makes |
|-----|--------|-------|
| linux | ubuntu-22.04 | `.deb` and `.AppImage` (`tools/package_linux.sh all`) |
| windows | windows-latest | installer and portable zip (`tools/package_windows.ps1`, Inno Setup from Chocolatey) |
| draft-release | ubuntu-latest | `SHA256SUMS`, then `gh release create --draft` with every file |

- The OpenSubtitles key is read from the `OS_API_KEY` repository secret and passed with
  `--dart-define`. Without the secret the build still works; users add their own key.
- Release notes start from `.github/release-notes.md`; edit them on the draft before
  pressing Publish. Nothing is public until then.
- It can also be started by hand (Actions → Release → Run workflow) for a tag that exists.
- macOS is not built while P9-04 is on hold.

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
| Plus Jakarta Sans font | OFL-1.1 | include `OFL.txt` |

Ship `THIRD_PARTY_NOTICES.md` in every package and show it in Settings → About.

**Codec patents:** Lume decodes H.264/HEVC/AAC via FFmpeg like VLC/mpv. Not legal
advice — if anyone distributes commercially, review patent licensing.

**Content:** Lume plays local files only. No piracy sources, no DRM circumvention.

## Repo files to add at setup
`LICENSE` (GPL-3.0, added in P9-03) · `README.md` · `CONTRIBUTING.md` ·
`CODE_OF_CONDUCT.md` (Contributor Covenant) · `SECURITY.md` ·
`.github/ISSUE_TEMPLATE/{bug,feature}.yml` · `.github/pull_request_template.md` ·
`THIRD_PARTY_NOTICES.md` · `.gitignore` (Flutter).
