# ADR 0002 — Local-first, no backend in v1

**Status:** Accepted · 2026-12-10

## Decision
v1 has no server. Data lives in local SQLite. Only outbound calls: OpenSubtitles and
LRCLIB, both user-triggered or cached. No accounts, no telemetry.

## Consequences
- Simple to ship and trust for an open-source player.
- Watch Party (v2) will need a small relay server — designed then, not now.
