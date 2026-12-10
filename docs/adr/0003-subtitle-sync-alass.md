# ADR 0003 — Subtitle sync with alass (bundled CLI)

**Status:** Accepted · 2026-12-10

## Context
"Sync to audio" needs speech-to-subtitle alignment. Options: ffsubsync (Python),
alass (Rust, fast, handles splits/framerate), writing our own.

## Decision
Bundle `alass-cli` + `ffmpeg`/`ffprobe` binaries per OS and call them as a process.
Simple offset mode first (`--no-splits`), full mode as "Deep sync".

## Consequences
- ~80MB extra per build for ffmpeg; use LGPL ffmpeg builds.
- alass is GPL-3.0 → shipped as a separate executable, not linked (see 09 licensing).
