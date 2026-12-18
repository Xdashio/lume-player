# 01 — Product Requirements (v1)

## Vision
A beautiful, fast, open-source desktop player for local video **and** music. It plays
anything (libmpv), looks like a modern streaming player, and fixes subtitles for you.

## Users
- **Watcher:** has movies/series on disk, wants great subtitles and audio-track control.
- **Listener:** has a local music library, wants a clean library, queue, lyrics, media keys.

## Platforms
Linux (x64), Windows 10/11 (x64), macOS 12+ (Apple Silicon + Intel). No mobile, no web.

v1.0 ships for Linux and Windows. macOS follows once a contributor has a Mac that can build
it (Flutter needs Xcode 15, so macOS 13.5 or later); see docs/13-MACOS-SETUP.md.

## v1 features

### Video
| ID | Feature | Acceptance |
|----|---------|-----------|
| V1 | Open local files | File picker, drag-and-drop, "Open with Lume", CLI arg; music files play in the mini bar (docs/07 — Opening music files) |
| V2 | Playback controls | Play/pause, ±10s, seek bar with buffered/hover time, volume, fullscreen |
| V3 | Resume | Reopening a file offers resume from last position (if >30s and <95%) |
| V4 | Subtitle tracks | List embedded + external tracks; on/off; auto-load same-name `.srt/.ass/.vtt` |
| V5 | Upload subtitle | Pick or drop a subtitle file onto the video |
| V6 | Subtitle offset | ±0.1s / ±1s nudges, shown in seconds, saved per file |
| V7 | Sync to audio | One click runs alass; result loads automatically; offset reported |
| V8 | Online subtitles | Search OpenSubtitles by hash then title; languages list with counts; download + load |
| V9 | Subtitle style | Font size, color, background, position; global setting |
| V10 | Audio tracks | List with language + channel layout (e.g. "English 7.1"); switch live |
| V11 | Playback panel | Speed 0.25–2x (custom via double-click), zoom Original/Fill/Stretch, volume boost 100–600% |
| V12 | Modify colors | Brightness, contrast, saturation, hue, per-control reset + reset all |
| V13 | Sleep timer | 15/30/45/60/90 min or "end of file"; fades audio last 10s |
| V14 | Mini-player | Always-on-top small window, keeps playing |
| V15 | Screenshot | Save frame to Pictures/Lume |
| V16 | Playlist (folder) | "Next episode" auto-plays next file in the same folder |

### Music
| ID | Feature | Acceptance |
|----|---------|-----------|
| M1 | Library folders | Add/remove folders; background scan; incremental rescan on launch |
| M2 | Browse | Songs, Albums, Artists, Playlists views; search across all |
| M3 | Queue | Play now/next/add to queue, reorder by drag, shuffle, repeat off/all/one |
| M4 | Gapless | No gap between consecutive tracks of the same album |
| M5 | Playlists | Create, rename, delete, add/remove, import/export `.m3u` |
| M6 | Equalizer | 10-band + presets + preamp; on/off |
| M7 | Synced lyrics | From embedded tags, sidecar `.lrc`, else LRCLIB; highlight current line; click to seek |
| M8 | OS media controls | Media keys + MPRIS/SMTC/Now Playing with title, artist, art |
| M9 | Mini bar + Now Playing | Persistent bar while browsing; full-screen view with art + lyrics |

### General
| ID | Feature | Acceptance |
|----|---------|-----------|
| G1 | Settings | All prefs persisted; reset to defaults |
| G2 | Keyboard shortcuts | See [08](08-SHORTCUTS.md) |
| G3 | Recent files | Home shows recent videos with progress |
| G4 | Single instance | Opening a file while running sends it to the existing window |
| G5 | Accessibility | Full keyboard navigation, focus rings, screen-reader labels |
| G6 | Theme | Follows the system light/dark setting live; override System/Dark/Light; video player stays dark (P8-07, ADR 0005) |

## Out of scope (v1)
Quality/server selectors · Watch Party (v2) · Casting (v2) · Network streams/URLs ·
DVD/Blu-ray menus · Tag editing · Mobile · Plugins · Telemetry.

## Non-functional requirements
| Area | Target |
|------|--------|
| Startup | Cold start to Home < 1.5s on a mid laptop |
| Open file | First frame < 500ms for local 1080p H.264 |
| 4K | 4K HEVC/AV1 plays smooth with hardware decoding |
| Scan | 10k tracks indexed < 60s, UI stays responsive |
| Memory | < 300MB idle while playing 1080p |
| Privacy | No telemetry. Network only for user-triggered subtitle/lyrics lookups |
| Offline | Everything except online subtitles/lyrics works offline |

## Success for v1
Releases for 3 OSes on GitHub; a 2h MKV with 3 audio tracks + 2 subtitle tracks
plays, switches, syncs and resumes correctly on all three.
