# 08 — Keyboard & mouse

Use `Ctrl` on Linux/Windows, `Cmd` on macOS. Shortcuts are handled with Flutter
`Shortcuts`/`Actions` at the route level; text fields swallow them while focused.

## Global
| Key | Action |
|-----|--------|
| Ctrl+O | Open file |
| Ctrl+K | Command palette (search everything, D-06) |
| Ctrl+F | Command palette too |
| Ctrl+1 / 2 / 3 / 4 | Recent / Songs / Albums / Artists |
| Ctrl+, | Settings |
| Ctrl+Shift+Q | Queue (the right panel on windows 1200 wide and up, D-07) |
| Ctrl+B | Show or hide the sidebar (D-04) |
| Alt+← / Alt+→ | Back / forward (also mouse side buttons; ⌘[ / ⌘] on macOS, D-05) |
| Ctrl+Q | Quit |
| Media keys | Play/pause, next, previous (via OS media controls) |

## Video player
| Key | Action |
|-----|--------|
| Space / K | Play / pause |
| ← / → | Seek −/+ seek step (10s default) |
| J / L | Seek −/+ 10s |
| Shift+← / Shift+→ | Seek −/+ 60s |
| 0–9 | Jump to 0%–90% |
| , / . | Frame back / forward (paused) |
| ↑ / ↓ | Volume +/− 5% |
| M | Mute |
| F / double-click | Fullscreen |
| Esc | Close panel → exit fullscreen → exit mini-player |
| C | Subtitles on/off |
| V | Cycle subtitle tracks |
| B | Cycle audio tracks (says "Only one audio track" when there is nothing to switch to) |
| Z / X | Subtitle offset −/+ 0.1s |
| Shift+Z / Shift+X | Subtitle offset −/+ 1s |
| [ / ] | Speed down / up one step |
| Backspace | Speed reset to 1x |
| S | Screenshot |
| P | Mini-player |
| N / Shift+N | Next / previous file in folder |
| G | Toggle settings panel |

On-screen OSD (top-left, 1s) confirms: "Subtitle offset +0.3s", "Speed 1.5x", "Volume 140%".

## Music
| Key | Action |
|-----|--------|
| Space | Play / pause (when not typing) |
| Ctrl+→ / Ctrl+← | Next / previous track |
| Ctrl+↑ / Ctrl+↓ | Volume |
| Ctrl+S | Shuffle toggle |
| Ctrl+R | Cycle repeat |
| Ctrl+L | Lyrics (the right panel on windows 1200 wide and up, else Now Playing) |
| Ctrl+E | Equalizer |
| Enter | Play selected |
| Double-click a song | Play the list from it |
| Ctrl/Cmd+click, Shift+click | Pick more songs, pick a run |
| Ctrl+A / Esc (on a song) | Pick the whole list / drop the picks |
| Delete (on a playlist song) | Remove the picked songs from the playlist |

## Mouse
| Input | Action |
|-------|--------|
| Click video | Play / pause |
| Double-click video | Fullscreen |
| Wheel over video | Volume ±5% |
| Wheel over seek bar | Seek ±5s |
| Right-click video | Context menu: subtitles, audio, speed, fullscreen, mini-player, always on top, sync to audio, screenshot, show in folder |
| Drop video | Open |
| Drop subtitle | Load subtitle |

### As built (P8-03)
- **N / Shift+N:** with several files opened together, moves through those. A video opened alone moves to the next or previous video in its folder, in natural order (`Episode 2` before `Episode 10`). The note says `Next: <name>`, or that it is the last (first) video.
- **End of a video:** the end screen shows (UX-03). An episode (`S01E02`, `1x02`, `Show - 02`) opened alone counts down 8 s and moves on to the next episode in the folder; Cancel stops the count. A film stops and offers Next video and Replay. A skip that lands at the end while paused counts too: mpv sends no end there, so sitting within 0.25 s of the end for 0.7 s shows the screen. Previous and next in the control bar are dimmed when there is nothing that way.
- **S:** saves `<video name> HH-MM-SS.png` to `<Pictures>/Lume` (on Linux the `XDG_PICTURES_DIR`), with a "Show in folder" toast. The picture is the video frame: Lume draws subtitles itself, so they are not in it.
- **Right-click menu:** Subtitles (Off and each track), Audio, Speed; Fullscreen, Mini-player, Always on top; Sync subtitles to audio, Screenshot, Show in folder (UX-03).
