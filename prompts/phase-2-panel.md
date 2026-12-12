# Phase 2 — Floating settings panel

## P2-01 — Panel shell
```
Task P2-01, branch p2/01-panel-shell.
Read docs/06 (Floating panel, Tile, Row, Toggle, Segmented, Slider) and docs/07 (Panel pages).
- Build reusable panel components in lib/features/video_player/presentation/panel/.
- Panel container with page stack + horizontal slide (reduce-motion → crossfade),
  header with back/title/action. Gear button + G key toggle it. Esc / outside click close.
- Golden tests for each component.
```

## P2-02 — Panel home
```
Task P2-02, branch p2/02-panel-home.
Read docs/07 (Panel pages → Home).
- 2×2 tiles: Subtitles, Audio, Speed, Zoom (live values from PlayerState).
- Rows: Sleep timer, Enable subtitles toggle, Playback settings, Subtitle settings.
- Navigation to sub-pages (placeholders for ones not built yet).
```

## P2-03 — Playback page
```
Task P2-03, branch p2/03-playback.
Read docs/04 (Speed, Zoom, Volume boost rows) and docs/07 (Playback).
- Speed segmented + double-click custom input (0.1–4); Zoom segmented; Volume boost slider.
- [ / ] / Backspace shortcuts now real.
- Unit tests for mpv calls per control.
```

## P2-04 — Modify colors
```
Task P2-04, branch p2/04-colors.
Read docs/04 (Brightness…Hue rows, incl. P0 findings) and docs/07 (Modify colors).
- Four sliders with UI ranges from 04, per-slider reset, Reset all.
- Mapping functions UI→mpv with unit tests.
```

## P2-05 — Audio tracks
```
Task P2-05, branch p2/05-audio-tracks.
Read docs/04 (Track labels, Audio track, Audio delay).
- Track label builder (pure function + tests) for audio and subtitle tracks.
- Audio page: list, ✓ selected, live switch; Audio delay sub-row (±ms).
- Save chosen track to media_prefs; restore on reopen. B key cycles.
```

## P2-05b — Audio delay per output device
```
Task P2-05b, branch p2/05b-device-delay. Read docs/04 (audio-delay, Audio delay).
- Bluetooth headphones and other outputs can play sound late, and the system does not
  always tell mpv. Note in docs/04 what you could and could not measure.
- Find the output in use: mpv's audio-device when set, else the system default
  (Linux: pactl, then wpctl; Windows: default render endpoint via win32 COM;
  macOS: "System default"). Re-check every few seconds while a file is open.
- Save a delay per output in settings (audio.deviceDelays: id → label, delay_ms).
- Applied delay = pipeline 0.035 s + output delay + per-file delay (P2-05).
  Switching output mid-play re-applies at once; OSD names the output when it has a delay.
- Audio delay page: This output / This video switch; This output shows the output's name.
  Reset clears the chosen one. Audio page row shows the total.
- Tests: delay math, probe parsing, save/restore per output, switch. Goldens.
```

## P2-06 — Sleep timer
```
Task P2-06, branch p2/06-sleep-timer.
Read docs/04 (Sleep timer) and docs/07 (Sleep timer page).
- Options 15/30/45/60/90/End of file; countdown on panel home row; 10s fade then pause.
- Tests with fake async.
```
