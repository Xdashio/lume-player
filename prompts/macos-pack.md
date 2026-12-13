# macOS pack — first Mac contributor (MacBook Pro Mid 2012, Intel)

For Claude Code running **on the Mac**. Read `docs/13-MACOS-SETUP.md` first: on macOS
Monterey 12.7.6 the app cannot be built (Flutter 3.50 needs Xcode 15+, Monterey stops at
Xcode 14.2). Run M0 on Monterey, then stop at the **decision gate**.

One prompt per Claude Code session. Paste the **header** first, then one prompt.
Wait for its report, review, then the next.

## Header (paste at the start of every session)
```
You are working on Lume (Flutter desktop player, media_kit/libmpv, Riverpod, drift) on
the contributor's Mac: MacBook Pro Mid 2012, dual-core Intel i5, Intel HD 4000.
Read AGENTS.md and docs/13-MACOS-SETUP.md before anything else.
Rules for this machine:
- No Homebrew. Install only what docs/13 section 2 lists, at those versions.
- Stop and ask me (the contributor) before: any sudo, any download that needs a sign-in,
  any macOS permission prompt, anything outside this repo and my home folder, deleting
  anything you did not create.
- Each task: its own branch mac/<id>-<name> off the latest main, conventional commits,
  push, open a DRAFT PR. Never merge. Check `git config user.email` is the email I use on
  GitHub; if unsure, ask me — never invent one.
- Save screenshots with `screencapture -x ~/lume-mac-reports/<id>/NN-name.png` (if it
  fails, ask me to allow Screen Recording for the terminal).
- Finish with a report: what passed, what failed (exact error), what you changed, what
  you could not check, and the screenshot list. Do not start the next task.
```

## M0 — Get ready (works on Monterey)

### M0-01 — Machine audit (read-only)
```
Task M0-01, no branch. Change nothing; only read.
Report: sw_vers, sysctl hw.model hw.memsize machdep.cpu.brand_string, free disk on /
(df -h /), whether the disk is SSD (diskutil info /), claude --version,
xcode-select -p, git --version, python3 --version, ruby -v, gem -v, which brew,
`git config --global user.name` / `user.email`.
Then say plainly: RAM enough for Sequoia (needs 3 GB+, 8 GB advised)? 40 GB free?
```

### M0-02 — Command Line Tools, git identity, clone
```
Task M0-02, no branch.
1. If `xcode-select -p` fails: run `xcode-select --install` and ask me to click Install;
   wait until `git --version` works.
2. Ask me which email is verified on my GitHub account; set git user.name/user.email
   globally to what I give you.
3. Clone https://github.com/Xdashio/lume-player into ~/development/lume-player.
   If push needs credentials, ask me to sign in (gh auth login or a token); never store
   a token in a file.
Report the clone's HEAD commit and `git config --global --list | grep user`.
```

### M0-03 — Flutter 3.50.3 and the Dart-only checks
```
Task M0-03, no branch.
1. Download the Flutter 3.50.3 stable macOS x64 zip from the official Flutter archive
   (docs.flutter.dev → SDK archive), unzip to ~/development/flutter, add its bin to PATH in
   ~/.zshrc. Do not use Homebrew.
2. Run: flutter --version, dart --version. If Dart refuses to start on this macOS, stop
   and report the exact error (that settles the decision gate on its own).
3. flutter config --enable-macos-desktop; flutter doctor -v (an Xcode error is expected
   on Monterey; report it, don't fix it).
4. In the repo: flutter pub get; dart run build_runner build -d; flutter analyze;
   flutter test. These need no Xcode.
Report versions, doctor output, analyze result and the test count / failures.
```

### M0-04 — Python, Rust, sync tools, test media
```
Task M0-04, no branch.
1. python3 -m pip install --user Pillow; check python3 -c "import PIL".
2. Install Rust with rustup (user-local, `-y`, no sudo); check cargo --version.
3. dart run tools/fetch_tools.dart --target macos-x64 --out ~/lume-tools
   (no app build needed with --out). It downloads ffmpeg/ffprobe 6.1.1 darwin-x64
   (SHA-256 checked) and builds alass-cli 2.0.0 with cargo — this cargo path has never
   run on macOS. If cargo fails, report the compiler error; do not patch alass.
4. Run ~/lume-tools/alass-cli --version, ffmpeg -version, ffprobe -version.
5. PATH=~/lume-tools:$PATH LUME_TEST_FONT="/System/Library/Fonts/Supplemental/Arial Bold.ttf"
   bash tools/make_test_media.sh
Report each version and the files in test-media/.
```

## Decision gate (people, not Claude Code)
Owner and contributor pick **Path A** (upgrade to Sequoia with OCLP, then Xcode 16.4) or
**Path B** (Monterey stays, builds come from elsewhere). See docs/13 section 1.
For Path A the contributor follows OCLP's own guide by hand, with a backup first.
After the upgrade, re-run M0-01 to confirm the new OS, then continue below.
Path B: skip M1-01 and M1-02, run M1-03 onward against a build made elsewhere, and
report problems without fixing them.

## M1 — Build and run (Path A)

### M1-01 — Xcode 16.4 and CocoaPods
```
Task M1-01, no branch.
1. Ask me to download Xcode 16.4 (.xip) from developer.apple.com/download/all and tell
   you its path. Unpack it (xip -x), move Xcode.app to /Applications.
2. Ask me to run (needs my password): sudo xcode-select -s /Applications/Xcode.app;
   sudo xcodebuild -license accept; sudo xcodebuild -runFirstLaunch.
3. CocoaPods: gem install --user-install cocoapods on the system Ruby, pinning any
   dependency that refuses Ruby 2.6 to its newest compatible version; add the gem bin
   dir to PATH. If that still fails after two tries, stop and propose rbenv + Ruby 3.3
   (a 20–40 min compile here) and wait for my OK.
4. flutter doctor -v must show Xcode ✓ and CocoaPods ✓.
Report versions and the doctor output.
```

### M1-02 — First debug build and engine spike
```
Task M1-02, branch mac/02-first-build.
1. flutter run -d macos --dart-define=SPIKE=true --dart-define=SPIKE_AUTO_PROBE=true
   (first build is slow: it downloads libmpv and runs pod install).
2. If the build fails, fix only what is macOS build config (Podfile, xcconfig,
   entitlements) and explain each change. Don't touch Linux/Windows files.
3. From the [SPIKE] lines, record the macOS result for every [verify macOS] item in
   docs/04: hwdec-current, volume-max 600 + readback, native vs vf colour properties
   (does the picture change?), track-list fields and channelscount.
4. Update the [verify macOS] markers in docs/04 with what you saw.
Screenshots: spike screen, a playing video. Commit, push, draft PR.
```

### M1-03 — Release build with bundled tools
```
Task M1-03, branch mac/03-release-tools.
1. flutter build macos --release; dart run tools/fetch_tools.dart (default target).
2. Check tools land in build/macos/Build/Products/Release/lume.app/Contents/MacOS/tools/
   and the app log shows ToolLocator using the bundled copies.
3. Open the .app (ask me to right-click → Open if Gatekeeper blocks it).
4. Note whether the App Sandbox blocks running the bundled tools.
Report sizes, paths, log lines. Screenshots of the app running. Draft PR only if you
changed something (docs count).
```

### M1-04 — Sandbox report (no fixes)
```
Task M1-04, branch mac/04-sandbox-report.
The app is sandboxed (macos/Runner/*.entitlements) with no network.client and only
user-selected read-only files. On the release build check and report:
- online subtitle search (needs OS_API_KEY: ask me for it, pass with --dart-define,
  never commit it) — does the request leave the app?
- reopen a recent video after quitting the app — can it still read the file?
- add a music folder, quit, relaunch — does the rescan read it?
- does the OpenSubtitles key/sign-in save (keychain)?
Write the findings into docs/13 section 4 with two options (keep sandbox + add
network.client and security-scoped bookmarks, or drop the sandbox for non-App-Store
builds). Do NOT change entitlements. The owner decides; that becomes an ADR.
```

## M2 — Check what's built, one area per prompt
Each M2 prompt: branch `mac/<id>-<name>`, fix only macOS behaviour behind
`Platform.isMacOS` in the service, tests for any fix, update `[verify macOS]` markers,
screenshots, draft PR. If a fix needs the sandbox decision, stop and say so.

### M2-01 — Video playback core (P1)
```
Task M2-01, branch mac/m2-01-playback.
Use test-media/multi.mkv and a real 1080p/4K file of mine (ask me for one).
Check: open file (Cmd+O dialog lists videos only), drag-and-drop, play/pause, seek,
wheel seek, every shortcut in docs/08 (report any Ctrl shortcut that should be Cmd on
macOS), fullscreen, resume prompt
after reopening, Home recent list + Remove + Show in Finder (open -R), no text over a
playing video and the title shown when paused, CPU use while playing 1080p.
A/V sync: play a flash/beep clip, compare with mpv if I have it; Lume uses
audio-delay 0.035 — report if macOS needs another value.
```

### M2-02 — Panel, colours, zoom, boost, sleep timer (P2-01..P2-04, P2-06)
```
Task M2-02, branch mac/m2-02-panel.
Check: panel opens (G) and every page; zoom modes; speed; volume boost 300% and 600%
audible; colours: brightness/contrast/saturation/hue each visibly change the picture
(lib/services/video_colors.dart — Linux uses vf lavfi, Windows native properties;
pick what works on macOS and document it in docs/04); sleep timer counts down and pauses.
Screenshots of each colour change.
```

### M2-03 — Audio tracks and per-device delay (P2-05, P2-05b)
```
Task M2-03, branch mac/m2-03-audio-outputs.
Check audio track switch 5.1 → 2.0 live and per-file delay restored after reopen.
lib/services/audio_output.dart reports "System default" on macOS. Make it return the
real current output (CoreAudio default device name + a stable id, or mpv
audio-device/audio-device-list with the coreaudio/ prefix dropped), so a delay saved
for headphones differs from speakers. Test with built-in speakers and wired headphones;
ask me to connect Bluetooth headphones if I have them. Update docs/04 Audio output.
```

### M2-04 — Local subtitles (P3)
```
Task M2-04, branch mac/m2-04-subtitles.
Check: sidecar .srt auto-loads, track picker, C and V keys, upload via dialog and drop,
manual offset X / Shift+X kept after reopen, style page (size, colour, outline,
position), ASS keeps its own look unless override is on, PGS shows.
```

### M2-05 — Online subtitles and sync (P4)
```
Task M2-05, branch mac/m2-05-online-sync.
Needs M1-04's sandbox decision if network is blocked — stop if so.
Check: online search by file and by title, download, accounts sign-in/out, downloads
left. Sync: test-media/offset.srt is late by 2 s; Start sync should shift by about
-2.0 s with the bundled alass (first real alass run anywhere), Deep sync works,
Cancel works, pgs.mkv is refused, embedded text sub syncs via ffmpeg.
Report alass's actual run time on this CPU.
```

### M2-06 — Music library and playback (P5, P6-01, P6-02)
```
Task M2-06, branch mac/m2-06-music.
Use test-media/album and a real folder of mine (ask). Check: Add folder dialog, scan
progress, rescan after relaunch, cover art, Songs/Albums/Artists, album/artist pages,
Cmd+F search, play an album gapless (listen for gaps between tracks), ReplayGain
setting, queue: play next, add to queue, shuffle, repeat, queue restored paused after
relaunch, video then music resume.
```

## M3 — Ongoing
- After each phase merges on main: run docs/10's manual checklist on macOS, one issue per
  failure tagged `macos`.
- Owns later: P6-06 macOS media keys / Now Playing widget, P9 macOS icon, `.dmg`,
  universal tools in fetch_tools.
