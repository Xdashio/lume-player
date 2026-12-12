# 10 — Testing

## Pyramid
| Level | Covers | Tools |
|-------|--------|-------|
| Unit | services, controllers, parsers, hashing, mappers | `flutter_test`, `mocktail` |
| Widget | panels, rows, sliders, seek bar, library views | `flutter_test`, golden files |
| Integration | open → play → switch tracks → sync → resume | `integration_test` on Linux CI (xvfb) |
| Manual | per-OS release checklist | below |

## Make mpv testable
`PlayerService` depends on a `PlayerEngine` interface:
```dart
abstract interface class PlayerEngine {
  Stream<EngineEvent> get events;
  Future<void> open(List<String> paths, {int index = 0});
  Future<void> setProperty(String name, String value);
  Future<void> command(List<String> args);
  // typed helpers: play, pause, seek, setRate, setVolume, setAudioTrack, setSubtitleTrack
}
```
`MediaKitEngine` (real) and `FakeEngine` (records calls, emits scripted events).
Unit tests assert the **mpv calls** each UI action produces (table in 04 = test cases).

## Must-have unit tests
- moviehash: known test vectors (OpenSubtitles sample values).
- LRC parser: multi-timestamp lines, `[offset:]`, malformed lines.
- Filename parser: `Movie.Name.2024.1080p`, `Show.S02E05`, `show 2x05`.
- Track label builder (04 rules).
- EQ filter string builder.
- Color mapping (UI value → mpv value).
- Resume rule (30s / 95%).
- OpenSubtitles client: 200 / 401 / quota / 429 with retry (dio mock adapter).
- LRCLIB client: 200 synced, 200 plain, instrumental, 404 → search fallback.
- Scanner: incremental (mtime), removal of vanished files, album grouping.
- DB migrations: each version upgrade.

## Test media (generated, never committed big files)
`tools/make_test_media.sh` (ffmpeg):
- `multi.mkv` — 30s testsrc video, 2 audio tracks (eng 5.1, jpn 2.0), 2 subtitle tracks (eng srt, fre ass).
- `offset.srt` — subtitles shifted by +2s (sync test).
- `pgs.mkv` — image subtitle (sync must refuse).
- `album/*.flac` — 3 tagged tones for gapless/library tests.

## Goldens
Control bar (playing), panel home, subtitles page, sync page (idle/running/done), playback page, colors page,
album grid, Now Playing with lyrics. Generated on Linux CI only (font rendering): `flutter test --update-goldens test/goldens`.
Golden tests carry the `golden` tag (`dart_test.yaml`).

## Manual release checklist (each OS)
- [ ] Opens via double-click (file association) and drag-and-drop
- [ ] Open file / Ctrl+O dialog lists only videos; `lume film.mkv` opens it
- [ ] With Lume open, opening another file sends it to the same window (no second window)
- [ ] Stop a video partway, reopen it: "Resume from …?" appears; closing the window keeps the spot
- [ ] Home lists recent videos with thumbnail and progress; right-click Remove and Show in folder work
- [ ] 4K HEVC plays smooth; hwdec active (debug overlay)
- [ ] Switch audio 5.1 → 2.0 live; switch subs; offset ±; sync works
- [ ] Online subtitle search + download (anonymous and signed in)
- [ ] Volume boost 300% audible; colors change; zoom modes
- [ ] Resume after relaunch; per-file sub delay restored
- [ ] Music: scan 1k tracks, gapless album, EQ, lyrics, media keys + OS widget
- [ ] Mini-player always-on-top; sleep timer fades
- [ ] Fresh install on clean VM (no dev deps) launches
