# Phase 7 — Lyrics & Now Playing

## P7-01 — Lyrics service
```
Task P7-01, branch p7/01-lyrics.
Read docs/05 (LRCLIB) and docs/03 (lyrics table).
- LRC parser in an isolate (multi-timestamps, [offset:], malformed lines) + tests.
- LrclibClient (/get, /search, User-Agent) + tests (synced, plain, instrumental, 404).
- LyricsService lookup order exactly as 05; cache incl. `none` with 30-day retry.
```

## P7-02 — Now Playing
```
Task P7-02, branch p7/02-now-playing.
Read docs/07 (Now Playing) and docs/06 (Motion slow).
- Overlay opened from mini bar: large art, blurred art background, title/artist/album,
  controls, shuffle/repeat, volume. Esc closes.
```

## P7-03 — Lyrics + queue tabs
```
Task P7-03, branch p7/03-lyrics-view.
- Synced view: highlight current line, auto-scroll (pauses 4s after manual scroll),
  click line = seek. Plain view. "No lyrics found" + Retry. Instrumental.
- Queue tab with reorder/remove/clear. Ctrl+L opens lyrics.
```
