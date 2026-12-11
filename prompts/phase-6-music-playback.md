# Phase 6 — Music playback

## P6-01 — Music mode
```
Task P6-01, branch p6/01-music-mode.
Read docs/02 (One player, two modes) and docs/04 (Music vs video).
- PlayerService music mode: vid=no, media_kit Playlist, gapless/prefetch, ReplayGain setting.
- Starting video pauses music and vice versa. Track play_count/last_played_at.
- Verify gapless with tools album/*.flac (no audible gap).
```

## P6-02 — Queue
```
Task P6-02, branch p6/02-queue.
- QueueController: play now / next / add, reorder, remove, clear, shuffle, repeat off/all/one,
  using player.add/move/remove (never reopen the playlist mid-play).
- Persist to queue_state; restore (paused) on launch. Tests.
```

## P6-03 — Mini bar
```
Task P6-03, branch p6/03-mini-bar.
Read docs/06 (Mini bar).
- 72h bar on every route except /player; seek, volume, lyrics + queue buttons (open P7 views later).
- Music shortcuts from docs/08.
```

## P6-04 — Playlists
```
Task P6-04, branch p6/04-playlists.
- Create/rename/delete, add/remove tracks, drag reorder, .m3u import/export (relative paths).
- Context menu "Add to playlist ›" now real.
```

## P6-05 — Equalizer
```
Task P6-05, branch p6/05-eq.
Read docs/04 (Equalizer).
- Filter-string builder (pure + tests), 10 bands, preamp, presets, debounce 150ms.
- EQ dialog (Ctrl+E) per docs/07; persisted eq.* settings.
```

## P6-06 — OS media controls
```
Task P6-06, branch p6/06-media-session.
Read docs/05 (OS media controls).
- MediaSessionService interface + Linux (MPRIS) / Windows+macOS (flutter_media_session) impls,
  chosen by Platform. Publish metadata + art + position; handle play/pause/next/prev/seek/stop.
- Active for music and video. Media keys work on Linux (verify with playerctl).
- Note anything unverified on Windows/macOS in the PR.
```
