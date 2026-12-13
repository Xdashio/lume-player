# 13 — macOS contributor setup

Lume is **one codebase**. A macOS contributor builds the same app, checks it on macOS and
owns the macOS-only parts. This page is for the first macOS machine on the team:

| | |
|---|---|
| Machine | MacBook Pro 13-inch, Mid 2012 (`MacBookPro9,2`), 2.5 GHz dual-core Intel i5, Intel HD 4000 |
| OS today | macOS Monterey 12.7.6 |
| Agent | Claude Code, already installed, runs the prompts in `prompts/macos-pack.md` |

Nothing has been set up on this Mac yet. Start at section 1.

## 1. The one blocker: Monterey cannot build this repo

| Fact | Source checked (Dec 2026) |
|------|---------------------------|
| The repo needs Dart `^3.14.2` (`pubspec.yaml`), so Flutter **3.50.2 or newer** (3.50.3 ships Dart 3.14.3; the Windows side is tested on 3.50.3). | `pubspec.yaml`, Flutter release list (`releases_macos.json`) |
| Flutter 3.44 and newer refuse Xcode below **15** (`xcodeRequiredVersion = 15`, recommended 16). Flutter 3.41.9 was the last that took Xcode 14. | `flutter_tools/lib/src/macos/xcode.dart` at tags 3.41.9, 3.44.9, 3.50.3 |
| The newest Xcode that runs on Monterey is **Xcode 14.2**. Xcode 15.0 needs Ventura 13.5. | Apple, "Xcode system requirements" |
| The macOS project uses Flutter's Swift Package Manager integration (`FlutterGeneratedPluginSwiftPackage`), which needs Xcode 15+. | `macos/Runner.xcodeproj/project.pbxproj` |
| Flutter 3.50's Dart SDK officially supports only the newest three macOS releases (Sequoia 15, Tahoe 26, Golden Gate 27). | dart.dev, "Get the Dart SDK" system requirements |
| Claude Code documents macOS 13.0+ as its minimum. It is installed here and may work, but Monterey is below the documented floor. | code.claude.com, "Advanced setup" |

So on Monterey the app **cannot be built** with the pinned SDK, and downgrading Flutter
would mean downgrading the whole project (Dart 3.11 vs 3.14, Riverpod 3, drift 2.36…).
Don't try that.

The built app *can* still run on Monterey: `MACOSX_DEPLOYMENT_TARGET = 12.0` and
`media_kit_libs_macos_video` downloads a universal (x86_64 + arm64) libmpv.

### Pick a path (owner + contributor decide before prompt M1-01)
| Path | What it means | Cost |
|------|---------------|------|
| **A. Upgrade the OS (suggested)** | Install macOS Sequoia 15.x with [OpenCore Legacy Patcher](https://dortania.github.io/OpenCore-Legacy-Patcher/) (OCLP lists `MacBookPro9,2` as supported; Sonoma and newer need 3 GB+ RAM). Then Xcode 16.4 (needs Sequoia 15.3+). Everything in the pack works. | Unofficial Apple OS on old hardware. Back up first. Done by the contributor by hand, not by Claude Code. Slow on 4 GB RAM; 8 GB+ strongly advised. |
| **B. Monterey as a test-only Mac** | Another machine (a newer Mac, or GitHub Actions `build-macos` on `macos-14` with an artifact upload step added) builds the app; this Mac only runs and checks it. Skip M1-01..M1-02 build steps. | No fixes can be built or tried on this Mac; every fix waits for a remote build. |

Path A also lifts Claude Code and Dart into their supported range.

## 2. What to install, and in what order
Homebrew is **not** used: Intel Macs are Homebrew Tier 3 and no new Intel bottles are
built, so every `brew install` would compile from source on a dual-core CPU.

| # | Tool | Version | How | Check |
|---|------|---------|-----|-------|
| 1 | Command Line Tools | for your Xcode | `xcode-select --install` (human clicks Install) | `git --version` |
| 2 | Xcode | **16.4** (Path A). Not installable on Monterey. | developer.apple.com/download/all (human signs in), unpack `.xip`, move to `/Applications` | `xcodebuild -version` |
| 3 | Xcode setup | | `sudo xcode-select -s /Applications/Xcode.app` · `sudo xcodebuild -license accept` · `sudo xcodebuild -runFirstLaunch` (human types the Mac password) | `xcrun --sdk macosx --show-sdk-version` |
| 4 | Flutter SDK | **3.50.3** stable, macOS x64 zip | unzip into `~/development/flutter`, add `~/development/flutter/bin` to `PATH` in `~/.zshrc` | `flutter --version` shows 3.50.3 / Dart 3.14.3 |
| 5 | CocoaPods | 1.16.x | `gem install --user-install cocoapods` on the system Ruby, pinning dependencies Ruby 2.6 can use; fallback: rbenv + Ruby 3.3 | `pod --version` |
| 6 | Rust (for alass) | stable via rustup | `curl https://sh.rustup.rs -sSf \| sh -s -- -y` (user-local, no sudo) | `cargo --version` |
| 7 | Python 3 + Pillow | system `python3` (3.9) | `python3 -m pip install --user Pillow` | `python3 -c "import PIL"` |
| 8 | ffmpeg for test media | 6.1.1 static | reuse the one `tools/fetch_tools.dart` downloads into `build/tools-cache/` | `ffmpeg -version` |
| 9 | GitHub CLI (optional) | latest | official macOS `.pkg` from the gh releases page (human runs the installer) | `gh auth status` |

You do not install libmpv: `media_kit_libs_macos_video` downloads it during the first
build (needs internet). alass has no macOS release binary; `fetch_tools.dart` builds
`alass-cli 2.0.0` with cargo (never tested on macOS before this pack).

**Disk (estimate):** keep **40 GB free** before you start. Xcode 16.4 needs about twice its
installed size while unpacking; Flutter SDK + caches, pub cache, Rust and one build add
roughly 8–10 GB. Path A's OS install needs its own space on top (follow OCLP's guide).

**RAM:** 8 GB or more makes Xcode builds bearable on this CPU; 4 GB will swap heavily.

## 3. Steps only a person can do
Claude Code must stop and ask the contributor for these:
- typing the Mac password for any `sudo` command
- signing in at developer.apple.com to download Xcode
- clicking Install in the Command Line Tools dialog
- macOS permission prompts: Screen Recording for the terminal (needed for screenshots),
  Files and Folders, Bluetooth pairing
- opening an unsigned build the first time (right-click → Open)
- the OS upgrade in Path A, and anything else that changes the machine outside the repo
- pushing with their GitHub credentials, and attaching screenshots to a PR

## 4. Known macOS risks to check (from the code, not yet seen on a Mac)
- **App Sandbox is on** (`macos/Runner/*.entitlements`: `app-sandbox`,
  `files.user-selected.read-only`, debug also `network.server`). There is **no
  `network.client`**, so OpenSubtitles and LRCLIB calls may fail. Files the user opened
  are readable only in that session, so recent files and music folders may be unreadable
  after relaunch (needs security-scoped bookmarks). Whether to keep the sandbox at all is
  an owner decision (ADR), not a fix to slip into a PR.
- **Colours (P2-04):** Linux uses `vf=@lumecolors:lavfi=[eq…,hue…]`, Windows uses mpv's
  native properties. macOS is unverified (docs/04 `[verify macOS]`).
- **Audio output delay (P2-05b):** macOS reports "System default" for every output, so
  per-device delay cannot tell speakers from headphones yet.
- **Bundled tools:** `fetch_tools.dart --target macos-x64` places tools for one arch only;
  a universal release needs both (later, P9).
- **Keychain:** `flutter_secure_storage` on an unsigned/ad-hoc build may fail to save the
  OpenSubtitles key and sign-in.

## 5. How we work together
- One prompt = one branch (`mac/<id>-short-name`) = one **draft** PR. Never merge your own
  PR; the owner merges.
- Commits must use an email that is **verified on your GitHub account** (or your GitHub
  `…@users.noreply.github.com` address), otherwise your commits don't count as yours on
  GitHub. Set it once: `git config --global user.email "<that email>"`.
- macOS-only code goes behind `Platform.isMacOS` in the relevant service, never a
  per-OS widget (AGENTS.md).
- When a check passes or fails, update the `[verify macOS]` marker in the doc that holds
  it (mostly docs/04) in the same PR.
- Screenshots: `screencapture -x ~/lume-mac-reports/<id>/NN-name.png`; the contributor
  drags them into the PR description.
- Claim a prompt in the project chat or an issue before running it, so two people never run
  the same one.
