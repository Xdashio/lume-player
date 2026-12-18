# 04 — Player engine (media_kit / mpv mapping)

All playback goes through `PlayerService`, which wraps one media_kit `Player`.
Use media_kit's typed API first; fall back to raw mpv via
`(player.platform as NativePlayer).setProperty(name, value)` / `.command([...])`.
mpv property reference: https://mpv.io/manual/stable/#properties

> ⚠️ Items marked **[verify macOS]** are verified on Linux and Windows (P0-04) and still need Phase 0 spike checks on macOS.

## Init options (set once)
| mpv option | Value | Why |
|-----------|-------|-----|
| `hwdec` | `auto-safe` (setting) | GPU decoding (**Windows: works** — `hwdec-current` = `d3d11va-copy`, `vo=libmpv`; **[verify macOS]**) |
| `audio-device` | `auto` (setting `audio.device`, UX-11) | The output picked in Settings → Audio & music; `auto` follows the system default. Changed live with `setProperty`; the list comes from `audio-device-list` |
| `keep-open` | `yes` | stay on last frame at EOF |
| `volume-max` | `600` | volume boost (**Linux: works** — no fallback; `setProperty('volume-max', '600')` enables `volume` up to 600; **Windows: works** — `getProperty('volume-max')` → `600.000000`, `volume` readback 100/300/600; objective WAV capture confirms +28.6 dB at 300% and +46.7 dB at 600% (mpv softvol is cubic); **[verify macOS]**) |
| `gapless-audio` | `weak` | gapless music |
| `prefetch-playlist` | `yes` | gapless music |
| `replaygain` | `album` (setting) | music loudness |
| `sub-auto` | `fuzzy` (`no` when `subs.autoLoadSidecar` is off) | auto-load sidecar subs |
| `audio-delay` | `0.035` | Flutter puts each frame on screen after mpv hands it over, once its own frame is drawn: about 25 ms later at 960x540 and 48 ms full window on a machine with no graphics card, while mpv's own `avsync` reads 0. Measured with a flash/beep clip, Lume and mpv side by side in one recording (so the recorder's error cancels): `0` = sound 25-48 ms early, `0.05` = up to 29 ms late, `0.035` = +11 ms at 960x540 and -12 ms full window, within one 60 Hz refresh. Subtitles land on the same frame as the picture (0 ms), so `sub-delay` stays 0. The Audio page's own delay (P2-05) adds to this |
| `video-timing-offset` | `0` | media_kit draws frames on the UI thread; the default 50 ms makes that thread wait for each frame and halved the frame rate (11.5 of 24 fps on Linux S/W rendering, full rate with `0`) |
| `slang` / `alang` | from settings, e.g. `en,eng` | default track choice |
| `screenshot-directory` | `<Pictures>/Lume` | |
| `screenshot-format` | `png` | |

The engine also makes the `VideoController` right after the `Player`, before any open. media_kit starts the player with `vid=no` and only turns video on when a controller attaches; a file opened before that (a file passed on the command line, or the first file picked from Home) played with sound and a black picture. `Player.open` waits for an attached controller, so there is no race.

## Control mapping
| UI control | Range / values | mpv | Notes |
|-----------|----------------|-----|-------|
| Play / pause | — | `player.playOrPause()` | |
| Seek | position | `player.seek(d)` | ±10s = relative |
| Volume | 0–100% | `player.setVolume()` | |
| Volume boost | 100–600% | `volume` = value | requires `volume-max=600` (**Linux: works** — no fallback; both `setProperty('volume', '300')` and `player.setVolume(300)` read back `300.0`; **Windows: works** — readback 100/300/600, PCM/WAV measured +28.6 dB at 300% and +46.7 dB at 600%; mpv applies cubic softvol `(volume/100)^3`, so normal-level content clips above 100% — use a tuned boost curve/limiter; **[verify macOS]**) |
| Mute | bool | `mute` | |
| Speed | 0.25, 0.5, 1, 1.5, 2, custom 0.1–4 | `player.setRate()` | pitch-corrected by default |
| Zoom: Original | — | `keepaspect=yes`, `panscan=0` | |
| Zoom: Fill | — | `keepaspect=yes`, `panscan=1.0` | crops to fill |
| Zoom: Stretch | — | `keepaspect=no` | |
| Brightness | −100…100 | native `brightness` (Windows); `vf=lavfi=[eq=brightness=…]` (Linux) | **Linux: native no-op / fallback: `vf=lavfi=[eq=…]`** — `setProperty('brightness', ...)` reads back the value but does not alter rendered frames on Linux (`S/W rendering` fallback); `vf=lavfi=[eq=brightness=value/100]` visibly changes pixels; **Windows: native works (H/W rendering)** — `setProperty('brightness', 80)` changed the `Video` texture (avg r 87→153); the bundled libmpv has no `eq` filter (`No such filter: 'eq'`), so use native (`brightness` = UI −100…100, neutral `0`); **[verify macOS]** |
| Contrast | 0–200% | native `contrast` (Windows); `vf=lavfi=[eq=contrast=…]` (Linux) | **Linux: native no-op / fallback: `vf=lavfi=[eq=…]`** — use `contrast=value/100` (neutral `1.0`); **Windows: native works (H/W rendering)** — map UI 0–200% to native `contrast=UI−100` (neutral `0`); `vf` unavailable (same missing `eq`); **[verify macOS]** |
| Saturation | 0–200% | native `saturation` (Windows); `vf=lavfi=[eq=saturation=…]` (Linux) | **Linux: native no-op / fallback: `vf=lavfi=[eq=…]`** — use `saturation=value/100` (neutral `1.0`); **Windows: native works (H/W rendering)** — map UI 0–200% to native `saturation=UI−100` (neutral `0`); `vf` unavailable (same missing `eq`); **[verify macOS]** |
| Hue | −180…180° | native `hue` (Windows); `vf=lavfi=[…,hue=h=…]` (Linux) | **Linux: native no-op / fallback: `vf=lavfi=[…,hue=h=value]`** — `eq` has no hue parameter, chain `,hue=h=<deg>` in `lavfi`; **Windows: native works (H/W rendering)** — map degrees directly to native `hue`; the bundled libmpv has no `hue` filter; **[verify macOS]** |
| Subtitle track | id / off | `player.setSubtitleTrack()` | `SubtitleTrack.no()` for off |
| Subtitles on/off | bool | Lume's overlay (not `sub-visibility`) | keeps selected track; Lume draws text subtitles from `sub-text`, so mpv's `sub-visibility` stays `no` (yes would draw them twice), except for tracks mpv draws (ASS style override row) |
| Load subtitle file | path | `command(['sub-add', path, 'select'])` | |
| Subtitle offset | ±ms | `sub-delay` (seconds, float; observed, since media_kit has no stream for it) | saved per file (`sub_delay_ms`); a new file starts at 0 because mpv keeps it across files |
| Subtitle size | 50–200% (style size 23–92, 46 = 100%) | Lume's overlay (P3-04) | Lume draws text subtitles itself, so the style goes to its overlay, not mpv's `sub-font-size`; saved in `subs.style` for every video |
| Subtitle color | hex | Lume's overlay | `#RRGGBB`; swatches White, Yellow, Cyan, Green, Pink |
| Subtitle outline | 0–5 | Lume's overlay | black outline under the text; 0 = none |
| Subtitle background | on/off + opacity 0–100% | Lume's overlay | `bg` is `#AARRGGBB`, its alpha is the opacity; default on at 70% black (the box shipped in Phase 1) |
| Subtitle position | 50–100 | Lume's overlay | like mpv `sub-pos`: 95 is the usual place, 100 the bottom edge, 50 the middle |
| ASS style override | bool | who draws: Lume or mpv | off (default): styled ASS/SSA tracks are drawn by mpv with their own look (`sub-ass=yes`, `sub-visibility=yes`) and Lume's overlay hides; on: Lume draws them in this style. Image subtitles (PGS, VobSub, DVB) are always drawn by mpv, since they have no text. C still hides either |
| Audio track | id | `player.setAudioTrack()` | |
| Audio delay | ±ms | `audio-delay` | pipeline 0.035 s + this output's delay + this video's delay (P2-05b) |
| Equalizer | 10 bands ±12dB + preamp | `af` (see below) | |
| Screenshot | — | `command(['screenshot'])` | |
| Next/prev file | — | `player.next()/previous()` | |
| Frame step | — | `command(['frame-step'])` / `frame-back-step` | paused only |

## Audio delay per output (P2-05b)
Bluetooth headphones and some HDMI receivers play sound 100-250 ms after
the app sends it, and PipeWire's own latency offset does not work for A2DP
(PipeWire issue 547), so Lume keeps a delay per output device.
- **Which output:** mpv's `audio-device` when the user picked one (the
  `pulse/`/`wasapi/` prefix is dropped so it matches the system id), else the
  system default: Linux `pactl get-default-sink` + `pactl list sinks`
  (description), then `wpctl inspect @DEFAULT_AUDIO_SINK@`; Windows the
  default render endpoint (`IMMDeviceEnumerator`, `PKEY_Device_FriendlyName`);
  macOS reports "System default" for now. Checked every 3 s while a file is
  open.
- **Saved:** settings key `audio.deviceDelays`, `{id: {label, delayMs}}`.
- **Applied:** `audio-delay` = 0.035 + output + video, re-sent when the output
  changes, with an OSD naming the output when its delay isn't 0.
- **Measured:** Linux pactl path, switching between two PulseAudio null sinks
  while playing (delay follows within 3 s). Not measured: real Bluetooth
  latency (no Bluetooth in the build sandbox). **[verify Windows]** device
  name and switching, **[verify macOS]**.

## Track labels
Build labels from track metadata (`language`, `title`, codec, channels). Read
`track-list` for channel layout when the typed `Track` lacks it (**Linux: works**, **Windows: works** — no fallback needed for counts, with layout-string fallback in app code: `track-list` exposes `audio-channels` and `demux-channel-count` (e.g. `6`, `2`), and `media_kit` `AudioTrack` mirrors them in `channelscount` and `channels`; `demux-channels` may report `"unknown6"`/`"unknown2"` when container/codec metadata lacks layout names, so map `channelscount` → `5.1`/`7.1`/`2.0` when `channels` is missing or `unknown*`; **[verify macOS]**).
- Audio: `English 7.1` · `Japanese 2.0 (Commentary)` · fallback `Track 2`
- Subtitles: `English` · `English (SDH)` · `English — external` · `[PGS] English`

## Phase 0 spike findings

### Linux
Verified on Linux (libmpv 0.37.0 / mpv-dev 2.2.0, `media_kit` 1.2.6, `media_kit_video` 2.0.1, Flutter 3.50.2 Impeller `OpenGLESSDF`, X11 `DISPLAY=:1`, Intel HD Graphics 3000 `i915` / Mesa 25.2.8) playing `test-media/multi.mkv` on `/spike`:
- **Rendering mode on Linux:** `S/W rendering` (`MPV_RENDER_API_TYPE_SW` via `FlPixelBufferTexture`), even with `VideoControllerConfiguration.enableHardwareAcceleration = true` (default) and Mesa GL/EGL/VA-API packages installed (`libegl1`, `libegl-mesa0`, `libgl1`, `libgles2`, `mesa-va-drivers`, `i965-va-driver`).
  - **Why:** In `media_kit_video` 2.0.1 (`linux/video_output.cc`), `video_output_new()` runs on the GTK main thread inside the method-channel handler and checks `eglGetCurrentDisplay()` / `eglGetCurrentContext()`. Under Flutter 3.50's Linux embedder (`OpenGLESSDF` Impeller on X11, including with `GDK_GL=gles` or `--no-enable-impeller`), no EGL context is bound on the GTK thread during that call (`media_kit: VideoOutput: EGL display or context is invalid.`), so `media_kit_video` falls back to `S/W rendering`.
  - **Required Linux system packages:** `libmpv-dev` (build), `libmpv2` (runtime), `libegl1`, `libgl1`, `libgles2`, and `mesa-va-drivers` (plus `i965-va-driver` / `intel-media-va-driver` for Intel VA-API `hwdec`).
- **`volume-max=600` + `volume=300`:** Works natively (`getProperty('volume-max')` → `600.000000`, `getProperty('volume')` → `300.000000`; `player.setVolume(300)` also sets `300.000000` without clamping).
- **Colors (`brightness`/`contrast`/`saturation`/`hue`):** Native mpv color properties did not alter rendered frames on Linux (`S/W rendering`; pixel averages on both `Video` widget and `player.screenshot()` remained unchanged). `vf=lavfi=[eq=brightness=0.5:contrast=1.5:saturation=1.5,hue=h=90]` visibly altered both `mpv` output and the Flutter `Video` widget (clearing with `vf=""` works).
- **`track-list` channel layout:** `getProperty('track-list')` returns full JSON (`audio-channels`, `demux-channel-count`, `demux-channels`). `AudioTrack` already exposes `channelscount` and `channels`; map numeric counts when `demux-channels` is `unknown*`.
- **Other controls exercised on `/spike`:** `playOrPause`, `seek`, `keepaspect`/`panscan` (`Original`/`Fill`/`Stretch`), `sub-delay`, `command(['sub-add', ..., 'select'])`, and 10-band `af=lavfi=[volume=...,equalizer=...]` + `af=""` all succeeded.

### Windows
Verified on Windows 11 23H2 (22631), Flutter 3.50.3 stable (Impeller `OpenGLESSDF`), `media_kit` 1.2.6, `media_kit_video` 2.0.1, `media_kit_libs_windows_video` 1.0.11 (`mpv v0.36.0-403-g652a1dd907`, FFmpeg n6.0) on `/spike` playing `test-media/multi.mkv`; built with Visual Studio 2022 Build Tools (MSVC 14.44, Windows SDK 10.0.26100):
- **Rendering mode:** **H/W rendering** (`media_kit: VideoOutput: Using H/W rendering.`; ANGLE Direct3D feature level 11_0 + Flutter texture). `VideoControllerConfiguration(hwdec: 'auto-safe')` → `hwdec-current=d3d11va-copy`, `vo=libmpv`.
- **`volume-max=600` + volume 100–600%:** Works. `getProperty('volume-max')` → `600.000000`; `volume` reads back `300.000000` for both `setProperty('volume', '300')` and `player.setVolume(300)`, and `player.setVolume(600)` reads back `600.000000`. Objective capture with `ao=pcm` (float WAV, 5.1) of a −63 dBFS 5 s tone measured **+28.6 dB at 300%** and **+46.7 dB at 600%**; mpv's softvol is cubic (`gain=(volume/100)^3`), so the boost is clearly audible and normal-level content clips above 100% — the UI should use a tuned boost curve/limiter.
- **Colors:** Native mpv `brightness`/`contrast`/`saturation`/`hue` **work under H/W rendering**. With playback active, `brightness=80` moved the Flutter `Video` widget average from `(r 86.7, g 90.6, b 87.1)` to `(r 153.4, g 167.2, b 155.5)`; setting all four changed it to `(r 93.8, g 177.1, b 118.4)`, and resetting returned near baseline. `player.screenshot()` did **not** reflect these native colour changes, so verify with widget/`RenderRepaintBoundary` pixels, not mpv screenshots. `vf=lavfi=[eq=…]` fails with `No such filter: 'eq'`.
- **Why `vf` fails on Windows:** the bundled libmpv build (media-kit/libmpv-win32-video-build 2023-09-24) compiles FFmpeg with `--disable-filters --enable-filter=overlay --enable-filter=equalizer`; `eq`, `hue`, `negate` and the audio `volume` filter are absent. **Fallback: native mpv properties, not `vf`.** Neutral is `0` for all four; UI contrast/saturation 0–200% map to native `value−100`, brightness maps directly (−100…100), hue maps directly (−180…180).
- **`track-list`:** matches Linux: `audio-channels`/`demux-channel-count` = `6`/`2`; `demux-channels` = `"unknown6"`/`"unknown2"`; typed `AudioTrack.channelscount` = `6`/`2`, `channels` = `"unknown6"`/`"unknown2"`; numeric fallback needed.
- **Other controls:** `seek(5s)` → `time-pos=5.000000`; zoom (`keepaspect`/`panscan`), `sub-delay=0.5`, and `command(['sub-add', ..., 'select'])` → `sid=3` all worked. `af=lavfi=[equalizer=…]` works, but `af=lavfi=[volume=…]` preamp fails (no `volume` filter); use the main `volume` property as preamp or omit it on Windows.

## Performance validation (P0-04-perf-check)
Tested on Linux (libmpv 0.37.0, `media_kit` 1.2.6, `media_kit_video` 2.0.1, Flutter 3.50.2 Impeller `OpenGLESSDF`, X11, Intel HD Graphics 3000 `i915` / Mesa 25.2.8). All clips generated with `tools/make_test_media.sh` + ffmpeg (H.264, CRF 22, `preset fast`). Playback via mpv `--vo=null --no-audio` for 60 s; CPU measured with `ps` (1 Hz), frame drops via mpv IPC `frame-drop-count` / `decoder-frame-drop-count`.

| Clip | Resolution | FPS | vf filter | frame-drop-count | decoder-frame-drop-count | Avg CPU | Max CPU | Pass (<1% drops) |
|------|------------|-----|-----------|------------------|-------------------------|---------|---------|------------------|
| 1080p30.mp4 | 1920×1080 | 30 | — | 0 | 0 | 72% | 75% | ✅ |
| 1080p60.mp4 | 1920×1080 | 60 | — | 0 | 0 | 119% | 123% | ✅ |
| 1080p60.mp4 | 1920×1080 | 60 | `lavfi=[eq=...]` | 0 | 0 | 125% | 130% | ✅ |

**Result:** All three scenarios pass (0 dropped frames, well under 1% threshold). CPU scales roughly linearly with frame rate; the `vf=lavfi` EQ filter adds ~5% CPU overhead. S/W rendering on this hardware (Intel HD 3000, ~2011 GPU) handles 1080p60 comfortably within a single core.

> **Note:** CPU % is relative to one core (100% = one core fully utilized). On multi-core systems, actual system load is lower.

## Video adjustments
- **Cross-platform colors decision:** Use the native mpv `brightness`/`contrast`/`saturation`/`hue` properties on **Windows** (H/W rendering; the bundled libmpv has no `eq`/`hue` filters), and `vf=lavfi=[eq=brightness=<b>:contrast=<c>:saturation=<s>,hue=h=<deg>]` on **Linux** (native properties are a no-op under S/W rendering). macOS still needs its own check. Keep the branch in `PlayerService`, never in widgets.
- **Windows value mapping:** native neutral is `0`: brightness = UI −100…100; contrast/saturation = UI 0–200% − 100; hue = UI −180…180°.
- **Zero-overhead default:** Only attach the `vf` filter when at least one color adjustment differs from its default (`brightness=0`, `contrast=100%`, `saturation=100%`, `hue=0°`). Remove the filter (`vf=""`) when all values are reset to default.

### Still needs macOS checks
- `volume-max=600` + `volume` 100–600% (audible boost + `getProperty` readback) on macOS; confirm whether VideoToolbox uses mpv's cubic softvol too.
- Confirm `vf=lavfi=[eq=...,hue=...]` vs native color properties and rendering mode (H/W vs S/W) on macOS.
- `track-list` JSON fields and `AudioTrack.channels` / `channelscount` on macOS.
- `hwdec=auto-safe` behavior on macOS (VideoToolbox).

## Equalizer
10 bands: 31, 62, 125, 250, 500, 1k, 2k, 4k, 8k, 16k Hz.
```
af = lavfi=[volume=<preamp>dB,equalizer=f=31:t=o:w=1:g=<g1>,…,equalizer=f=16000:t=o:w=1:g=<g10>]
```
Clear with `af=""`. Changing `af` may cause a tiny audio blip — debounce slider
updates (150ms). Presets: Flat, Bass Boost, Treble Boost, Vocal, Rock, Pop, Jazz,
Classical, Electronic, Loudness. A preset's preamp is never above minus its biggest
band boost, so presets can't clip. Moving a slider by hand makes the preset
"Custom". The saved equalizer is applied once at launch (`af` then stays on for
every file); the filter builder is `lib/services/eq_filter.dart`.

**Windows:** `af=lavfi=[equalizer=…]` works, but the bundled libmpv has no
lavfi `volume` filter, so `volume=<preamp>dB` fails to initialize. Omit the
preamp stage and apply it via the main `volume` property on Windows; Linux
keeps the full chain. `PlayerService` does this (`preampByVolume`): the volume
it sends mpv is multiplied by `10^(preamp/60)` (mpv's software volume is
cubic, so that is `preamp` dB), and volume readings are divided back, so the
app's volume slider is unchanged. Without it a boosting preset clips.

## Music vs video
- Audio-only files: open with `vid=no` (don't render cover art as video).
- Queue → media_kit `Playlist` so mpv handles gapless + prefetch.
- Queue edits (reorder/insert) use `player.move()/add()/remove()` — never reopen the playlist while playing.

## Events to observe
`position`, `duration`, `buffer`, `playing`, `completed`, `tracks`, `track`,
`volume`, `rate`, `width/height`, `error`, `playlist`. Plus raw `sub-delay`
(so keyboard nudges reflect in UI).

## Sleep timer
App-side `Timer` (`SleepTimer`, `features/video_player/application/`), stepping every
250 ms. At T−10s ramp `volume` to 0 over 10s, then pause and restore volume.
"End of file" mode sets `keep-open=always` so mpv stops at the end of the current file
instead of moving to the next, and pauses on `completed`; any other choice puts
`keep-open=yes` back. The engine reports `completed` only when a file ends (media_kit
also sends `false` when the next one starts). Not saved: closing the video turns it off.

## Resume logic
On open: look up `media_files` by media key. If `last_position` > 30s and < 95% of
duration → prompt (or auto per setting) → `seek`. Save position every 5s, on pause,
on close. Mark `completed` at ≥95%.

Built in `MediaHistoryService` (`services/media_history_service.dart`) and the
`WatchSession` controller (`features/video_player/application/`):
- Every open hashes the file (`file_hash.dart`, isolate) and upserts its row: new path,
  size, title, `last_played_at` = now; a known key keeps its position.
- `player.resume`: `ask` → toast "Resume from 1:02:13?" [Resume] [Start over]; the toast
  going away by itself resumes. `always` seeks at once; `never` starts at 0.
- "Every 5s" is 5s of media time while playing. Nothing is saved while the toast asks,
  so the offered position isn't overwritten. Close = `AppLifecycleListener.onExitRequested`.
- `completed` follows the latest save: watching again from the start clears it.
- Home thumbnail: `screenshot-to-file <appSupport>/thumbnails/<mediaKey>.jpg video`
  once, when playback is between 10% and 95%.
- Remove from recent clears `last_played_at`; the row (position, prefs) stays.
