# Phase 1 — Core video playback

## P1-01 — Engine abstraction
```
Task P1-01, branch p1/01-engine.
Read docs/10-TESTING.md (Make mpv testable) and docs/04 (Init options, Events).
- PlayerEngine interface exactly as docs/10; MediaKitEngine applies the init options in 04.
- FakeEngine that records every call and emits scripted events.
- Unit tests for MediaKitEngine init option list (via a thin seam) and FakeEngine.
Delete the P0 spike route only if everything it proved is now covered.
```

## P1-02 — PlayerService + PlayerController
```
Task P1-02, branch p1/02-player-service.
Read docs/02 (One player two modes, State flow) and docs/04 (Control mapping).
- PlayerService over PlayerEngine: open, play/pause, seek, volume, mute, rate; streams.
- freezed PlayerState with the fields listed in docs/02.
- PlayerController (Riverpod Notifier); position throttled to 4/s.
- Unit tests with FakeEngine: each action → expected engine calls.
```

## P1-03 — Video screen
```
Task P1-03, branch p1/03-video-screen.
Read docs/06 (Top bar, scrims, Motion) and docs/07 (Video player).
- /player route: Video surface, top/bottom scrims, top bar (back + centered title).
- Chrome + cursor auto-hide after 2.5s idle while playing; show on mouse move.
- Click = play/pause, double-click = fullscreen (window_manager).
- Widget tests for auto-hide logic (fake timer).
```

## P1-04 — Control bar + seek bar
```
Task P1-04, branch p1/04-controls.
Read docs/06 (Control bar, Seek bar, Slider).
- Control bar left/right groups as in 06 (mini-player + gear buttons can be inert for now).
- Seek bar: buffered, hover time bubble, grows on hover, local drag state, chapter ticks.
- Volume button with hover-expand slider; time in mono tabular font.
- Golden test for the control bar.
```

## P1-05 — Opening files
```
Task P1-05, branch p1/05-open-files.
Read docs/01 (V1, G4) and docs/07 (Home empty state).
- Home empty state + drop zone; Ctrl+O file picker (file_selector, video extensions in docs/09).
- desktop_drop onto Home and onto the player.
- CLI argument opens a file; single instance forwards new files to the running window.
```

## P1-06 — Media key, resume, recent
```
Task P1-06, branch p1/06-resume.
Read docs/03 (Media key, media_files, media_prefs) and docs/04 (Resume logic).
- services/file_hash.dart: OpenSubtitles moviehash in an isolate + test vectors.
- Save position every 5s / on pause / on close; completed at ≥95%.
- Resume toast per docs/07 flow, honoring player.resume setting.
- Home recent grid (thumbnail, progress, "Resume h:mm:ss", context menu).
```

## P1-07 — Shortcuts + OSD
```
Task P1-07, branch p1/07-shortcuts.
Read docs/08-SHORTCUTS.md (Global + Video player).
- Implement all video-player shortcuts that have backing features now; stub the rest
  with TODO intents (wired in later phases).
- OSD overlay (top-left, 1s) for volume, speed, seek, offset.
- Tests: key → intent → controller call.
```
