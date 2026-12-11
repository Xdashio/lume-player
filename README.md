# Lume

A fast, beautiful, open-source desktop player for **video and music**.
Linux · Windows · macOS. Powered by [mpv](https://mpv.io) through
[media_kit](https://github.com/media-kit/media-kit), built with Flutter.

> 🚧 Pre-alpha. Nothing to download yet.

## Planned for v1
- Plays almost any video or audio format, with hardware decoding
- Subtitles: embedded, drag-and-drop, online search (OpenSubtitles), **one-click sync to audio**
- Audio track switching, speed, zoom, volume boost up to 600%, color controls
- Resume where you left off, sleep timer, mini-player
- Music library, queue, playlists, gapless playback, equalizer, synced lyrics
- Media keys and OS media controls
- No accounts, no telemetry. Your files stay on your machine.

## Building
See [docs/09-BUILD-RELEASE.md](docs/09-BUILD-RELEASE.md) (Windows contributors: [docs/12-WINDOWS-SETUP.md](docs/12-WINDOWS-SETUP.md)).

### Linux system packages (Ubuntu / Debian)
```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev libmpv-dev mpv \
  libegl1 libgl1 libgles2 mesa-va-drivers
```
(For Intel VA-API hardware decoding, also ensure `i965-va-driver` or `intel-media-va-driver` is installed.)

## Contributing
Read [AGENTS.md](AGENTS.md) and [docs/README.md](docs/README.md) first. Work follows
[docs/11-ROADMAP.md](docs/11-ROADMAP.md).

## License
GPL-3.0-or-later. Third-party components: see `THIRD_PARTY_NOTICES.md`.

##smiley face 
#1