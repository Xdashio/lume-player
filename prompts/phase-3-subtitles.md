# Phase 3 — Local subtitles

## P3-01 — Subtitle tracks page
```
Task P3-01, branch p3/01-sub-tracks.
Read docs/04 (Subtitle rows) and docs/07 (Subtitles page).
- Subtitles page: Off, embedded + sidecar tracks (labels from P2-05), ✓ selected.
- Enable-subtitles toggle uses sub-visibility. C toggles, V cycles.
- Auto-load sidecar per subs.autoLoadSidecar; preferred languages via slang.
- Persist selection in media_prefs.
(Upload / Sync / Search online rows visible but may be inert until their tasks.)
```

## P3-02 — Upload / drop subtitle
```
Task P3-02, branch p3/02-sub-upload.
- "Upload subtitle file" row → picker (srt, ass, ssa, vtt, sub); drop subtitle on video.
- sub-add + select; row in external_subtitles (source=upload); restored on reopen.
```

## P3-03 — Offset
```
Task P3-03, branch p3/03-sub-offset.
Read docs/04 (sub-delay) and docs/07 (Sync to audio page — manual part only).
- Sync page with big offset readout and −1 / −0.1 / +0.1 / +1 buttons (Start sync inert).
- Z/X and Shift+Z/X shortcuts; OSD; observe sub-delay so all inputs stay in sync.
- Persist sub_delay_ms per file; restore on reopen. Tests.
```

## P3-04 — Subtitle style
```
Task P3-04, branch p3/04-sub-style.
Read docs/04 (style rows) and docs/07 (Subtitle style).
- Style page (size, color swatches, outline, background + opacity, position, ASS override)
  with live effect; saved to subs.style as the global default.
```
