# Lume documentation

Lume is an open-source desktop media player for **video and music** on Linux, Windows
and macOS. Flutter UI, libmpv playback (via media_kit), local-first, no backend in v1.

| # | Doc | Read it when you… |
|---|-----|-------------------|
| 01 | [PRD](01-PRD.md) | need to know what v1 is and isn't |
| 02 | [Architecture](02-ARCHITECTURE.md) | add code anywhere |
| 03 | [Data model](03-DATA-MODEL.md) | touch the database or settings |
| 04 | [Player engine](04-PLAYER-ENGINE.md) | wire any playback control to mpv |
| 05 | [Integrations](05-INTEGRATIONS.md) | call OpenSubtitles, LRCLIB, alass or OS media controls |
| 06 | [Design spec](06-DESIGN-SPEC.md) | build any widget |
| 07 | [Screens & flows](07-SCREENS-AND-FLOWS.md) | build a screen or panel |
| 08 | [Shortcuts](08-SHORTCUTS.md) | handle keyboard/mouse input |
| 09 | [Build & release](09-BUILD-RELEASE.md) | touch CI, packaging, licensing |
| 10 | [Testing](10-TESTING.md) | write tests |
| 11 | [Roadmap](11-ROADMAP.md) | pick the next task |
| 12 | [Windows setup](12-WINDOWS-SETUP.md) | Windows contributors start here |
| 13 | [macOS setup](13-MACOS-SETUP.md) | macOS contributors start here |
| TM | [Threat model](../THREAT-MODEL.md) | touch file parsing, network calls, processes or the single-instance pipe |
| ADR | [Decisions](adr/) | wonder *why* something is the way it is |

## Glossary
- **mpv / libmpv** — the playback engine. media_kit embeds it.
- **Media key** — stable ID for a file: OpenSubtitles moviehash (see 03).
- **Panel** — the floating settings card over the video (bottom-right).
- **Now Playing** — full-screen music view. **Mini bar** — persistent music bar at the bottom.
- **Mini-player** — small always-on-top window for video.
