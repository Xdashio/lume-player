# 11 — Roadmap & phases

Each task = one branch = one PR. IDs map to prompts in `prompts/`.
A phase ends with a **demo** that must work on Linux `--release`.

## Phase 0 — Foundations
| ID | Task | Done when |
|----|------|-----------|
| P0-01 | Scaffold Flutter app (linux/windows/macos only), folders per 02, lints, Inter font | app runs, `flutter analyze` clean |
| P0-02 | Tokens + theme + app shell (rail, routes, empty screens) | shell matches 06 colors/type |
| P0-03 | CI `ci.yml` (format, analyze, test, 3 OS builds) | green on PR |
| P0-04 | **Engine spike:** play a file, verify every **[verify P0]** item in 04 on 3 OSes | findings written into 04 |
| P0-05 | drift DB v1 + SettingsService + Result/LumeError | migration test passes |
**Demo:** shell opens on all 3 OSes; spike report merged.

## Phase 1 — Core video playback
| ID | Task |
|----|------|
| P1-01 | PlayerEngine interface + MediaKitEngine + FakeEngine |
| P1-02 | PlayerService + PlayerController (state, throttled position) |
| P1-03 | Video screen: video surface, scrims, auto-hide chrome, top bar |
| P1-04 | Control bar + seek bar (hover time, buffered) + volume |
| P1-05 | Open file: picker, drag-drop, CLI arg, single instance |
| P1-06 | moviehash + media_files + resume flow + recent files on Home |
| P1-07 | Video shortcuts (08) + OSD |
**Demo:** open a movie, seek, fullscreen, quit, reopen → resume.

## Phase 2 — Settings panel & playback controls
| ID | Task |
|----|------|
| P2-01 | Floating panel shell: pages, slide nav, close rules |
| P2-02 | Panel home: tiles + rows |
| P2-03 | Playback page: speed (+custom), zoom, volume boost |
| P2-04 | Modify colors page |
| P2-05 | Audio tracks page + labels + audio delay |
| P2-05b | Audio delay per output device |
| P2-06 | Sleep timer |
**Demo:** every control in the reference screenshots works (except quality/server).

## Phase 3 — Subtitles (local)
| ID | Task |
|----|------|
| P3-01 | Subtitle tracks page: embedded + sidecar, on/off, cycle |
| P3-02 | Upload / drop subtitle file |
| P3-03 | Offset controls + per-file persistence |
| P3-04 | Subtitle style page + settings defaults |
**Demo:** load external .srt, nudge offset, relaunch → offset kept.

## Phase 4 — Online subtitles & sync
| ID | Task |
|----|------|
| P4-01 | OpenSubtitles client (login, search, download, errors) + tests |
| P4-02 | Filename parser + search fallback |
| P4-03 | Languages list with counts → results → download & load |
| P4-04 | Accounts settings (sign-in, own key, quota) |
| P4-05 | fetch_tools script (alass, ffmpeg) + dev PATH fallback |
| P4-06 | SyncService (extract, quick/deep, cancel, timeout) + Sync page |
**Demo:** download English subs, then fix `offset.srt` with Start sync.

## Phase 5 — Music library
| ID | Task |
|----|------|
| P5-01 | Library folders + scanner isolate (incremental) + progress |
| P5-02 | Cover art extraction + cache |
| P5-03 | Songs / Albums / Artists views + detail pages |
| P5-04 | Search across library |
**Demo:** add a 1k-track folder, browse while it scans.

## Phase 6 — Music playback
| ID | Task |
|----|------|
| P6-01 | Music mode in PlayerService (`vid=no`, Playlist, gapless, ReplayGain) |
| P6-02 | Queue: play now/next/add, reorder, shuffle, repeat, persisted queue |
| P6-03 | Mini bar |
| P6-04 | Playlists + .m3u import/export |
| P6-05 | Equalizer dialog + presets |
| P6-06 | MediaSessionService (MPRIS / SMTC / Now Playing) + media keys |
**Demo:** play an album gaplessly; control it from OS media keys.

## Phase 7 — Lyrics & Now Playing
| ID | Task |
|----|------|
| P7-01 | LRC parser + LyricsService (embedded → .lrc → LRCLIB) + cache |
| P7-02 | Now Playing overlay (art, blur bg, controls) |
| P7-03 | Synced lyrics view (highlight, auto-scroll, click-seek) + queue tab |
**Demo:** song with synced lyrics scrolls in time.

## Phase 8 — Polish
| ID | Task |
|----|------|
| P8-01 | Mini-player window |
| P8-02 | Settings screen (all sections) |
| P8-03 | Next/prev file in folder, screenshots, context menu |
| P8-04 | Accessibility pass (focus, semantics, reduce motion) |
| P8-05 | Performance pass (startup, scan, memory targets in 01) |
| P8-06 | Error/empty states + toasts everywhere |
| P8-07 | Follow system light/dark theme: light palette in 06, theme-aware tokens, `ui.themeMode`, player stays dark (ADR 0005) |
| P8-08 | Player controls polish: CC button opens the Subtitles page (C key stays the quick toggle); no dead buttons (mini-player hidden until P8-01 is in) |
| P8-09 | Layout pass: Settings content width and sections on wide windows, consistent page padding and headers across Home/Music/Settings, list column widths, mini bar spacing |
| P8-10 | Artwork & identity: signature Lume mark, branded art for songs/albums with no cover (album disc), friendlier "Unknown artist/album" display, long mix titles |

## Known risks
| Area | Risk | Mitigation / Revisit |
|------|------|----------------------|
| Linux S/W rendering (media_kit_video 2.0.1 EGL bug) | H/W acceleration unavailable on Linux due to missing EGL context on GTK thread; falls back to S/W rendering. Current perf (1080p60 @ 0 drops, ~120% CPU on Intel HD 3000) is acceptable but margin is thin for 4K / HDR / high-bitrate. | Revisit in P8-05; check for newer `media_kit_video` or upstream fix (mpv render API / Flutter embedder EGL sharing). |

## Phase 9 — Release
| ID | Task |
|----|------|
| P9-01 | App icon + metadata |
| P9-02 | Linux AppImage (bundled libmpv) + .deb + file associations |
| P9-03 | Windows Inno Setup installer + portable zip + file associations |
| P9-04 | macOS universal .dmg (unsigned v1) + document types |
| P9-05 | `release.yml`, SHA256SUMS, THIRD_PARTY_NOTICES |
| P9-06 | README screenshots, manual checklist (10) on 3 OSes → tag v1.0.0 |

## v2 (later, not now)
Watch Party (relay server + sync protocol) · Casting (Chromecast/DLNA) · Flatpak/Flathub ·
crossfade · plugins.
