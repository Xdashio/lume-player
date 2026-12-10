# ADR 0001 — Flutter + media_kit (libmpv)

**Status:** Accepted · 2026-12-10

## Context
Need one codebase for Linux/Windows/macOS that plays every format with hardware
decoding, real subtitle rendering (ASS) and multi-audio, plus a polished custom UI.

## Options
- **Rust + Slint + libmpv:** proven (Stremio Native), but more glue code and slower UI work.
- **Tauri + libmpv plugin:** React UI, but Linux window embedding was experimental.
- **Flutter + media_kit:** libmpv under the hood, mature desktop support, shipped apps on all 3 OSes.

## Decision
Flutter + media_kit. Owner already knows Flutter.

## Consequences
- Playback quality = mpv. We never write decoding/sync code.
- No desktop cross-compiling: CI builds each OS on its own runner.
- Advanced mpv features go through `NativePlayer.setProperty`/`command` in `PlayerService`.
