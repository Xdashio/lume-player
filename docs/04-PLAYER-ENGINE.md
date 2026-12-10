# 04 — Player engine (media_kit / mpv mapping)

All playback goes through `PlayerService`, which wraps one media_kit `Player`.
Use media_kit's typed API first; fall back to raw mpv via
`(player.platform as NativePlayer).setProperty(name, value)` / `.command([...])`.
mpv property reference: https://mpv.io/manual/stable/#properties

> ⚠️ Items marked **[verify P0]** must be proven in the Phase 0 spike on all 3 OSes.

## Init options (set once)
| mpv option | Value | Why |
|-----------|-------|-----|
| `hwdec` | `auto-safe` (setting) | GPU decoding |
| `keep-open` | `yes` | stay on last frame at EOF |
| `volume-max` | `600` | volume boost **[verify P0]** |
| `gapless-audio` | `weak` | gapless music |
| `prefetch-playlist` | `yes` | gapless music |
| `replaygain` | `album` (setting) | music loudness |
| `sub-auto` | `fuzzy` | auto-load sidecar subs |
| `slang` / `alang` | from settings, e.g. `en,eng` | default track choice |
| `screenshot-directory` | `<Pictures>/Lume` | |
| `screenshot-format` | `png` | |

## Control mapping
| UI control | Range / values | mpv | Notes |
|-----------|----------------|-----|-------|
| Play / pause | — | `player.playOrPause()` | |
| Seek | position | `player.seek(d)` | ±10s = relative |
| Volume | 0–100% | `player.setVolume()` | |
| Volume boost | 100–600% | `volume` = value | requires `volume-max=600` **[verify P0]** |
| Mute | bool | `mute` | |
| Speed | 0.25, 0.5, 1, 1.5, 2, custom 0.1–4 | `player.setRate()` | pitch-corrected by default |
| Zoom: Original | — | `keepaspect=yes`, `panscan=0` | |
| Zoom: Fill | — | `keepaspect=yes`, `panscan=1.0` | crops to fill |
| Zoom: Stretch | — | `keepaspect=no` | |
| Brightness | −100…100 | `brightness` | **[verify P0]** works with media_kit's render path; fallback `vf=lavfi=[eq=…]` |
| Contrast | 0–200% | `contrast` = value−100 | same |
| Saturation | 0–200% | `saturation` = value−100 | same |
| Hue | −180…180° | `hue` = value×100/180 | same |
| Subtitle track | id / off | `player.setSubtitleTrack()` | `SubtitleTrack.no()` for off |
| Subtitles on/off | bool | `sub-visibility` | keeps selected track |
| Load subtitle file | path | `command(['sub-add', path, 'select'])` | |
| Subtitle offset | ±ms | `sub-delay` (seconds, float) | saved per file |
| Subtitle size | 20–100 | `sub-font-size` | |
| Subtitle color | hex | `sub-color` | `#RRGGBB` |
| Subtitle outline | 0–5 | `sub-border-size` | |
| Subtitle background | hex+alpha | `sub-back-color`, `sub-border-style=opaque-box` | |
| Subtitle position | 50–100 | `sub-pos` | |
| ASS style override | bool | `sub-ass-override` = `force`/`scale` | apply style to ASS too |
| Audio track | id | `player.setAudioTrack()` | |
| Audio delay | ±ms | `audio-delay` | |
| Equalizer | 10 bands ±12dB + preamp | `af` (see below) | |
| Screenshot | — | `command(['screenshot'])` | |
| Next/prev file | — | `player.next()/previous()` | |
| Frame step | — | `command(['frame-step'])` / `frame-back-step` | paused only |

## Track labels
Build labels from track metadata (`language`, `title`, codec, channels). Read
`track-list` for channel layout when the typed `Track` lacks it **[verify P0]**.
- Audio: `English 7.1` · `Japanese 2.0 (Commentary)` · fallback `Track 2`
- Subtitles: `English` · `English (SDH)` · `English — external` · `[PGS] English`

## Equalizer
10 bands: 31, 62, 125, 250, 500, 1k, 2k, 4k, 8k, 16k Hz.
```
af = lavfi=[volume=<preamp>dB,equalizer=f=31:t=o:w=1:g=<g1>,…,equalizer=f=16000:t=o:w=1:g=<g10>]
```
Clear with `af=""`. Changing `af` may cause a tiny audio blip — debounce slider
updates (150ms). Presets: Flat, Bass Boost, Treble Boost, Vocal, Rock, Pop, Jazz,
Classical, Electronic, Loudness.

## Music vs video
- Audio-only files: open with `vid=no` (don't render cover art as video).
- Queue → media_kit `Playlist` so mpv handles gapless + prefetch.
- Queue edits (reorder/insert) use `player.move()/add()/remove()` — never reopen the playlist while playing.

## Events to observe
`position`, `duration`, `buffer`, `playing`, `completed`, `tracks`, `track`,
`volume`, `rate`, `width/height`, `error`, `playlist`. Plus raw `sub-delay`
(so keyboard nudges reflect in UI).

## Sleep timer
App-side `Timer`. At T−10s ramp `volume` to 0 over 10s, then pause and restore volume.
"End of file" mode pauses on `completed`.

## Resume logic
On open: look up `media_files` by media key. If `last_position` > 30s and < 95% of
duration → prompt (or auto per setting) → `seek`. Save position every 5s, on pause,
on close. Mark `completed` at ≥95%.
