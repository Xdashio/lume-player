# Lume

A fast, quiet desktop player for **video and music**. Linux and Windows.
Powered by [mpv](https://mpv.io) through
[media_kit](https://github.com/media-kit/media-kit), built with Flutter.

![Songs](docs/images/songs.png)

| Now playing | Albums |
|---|---|
| ![Now playing with synced lyrics](docs/images/now-playing.png) | ![Albums](docs/images/albums.png) |

## Features

**Video**
- Plays almost any format mpv plays, with hardware decoding (Fast, Compatible or Off)
- Picks up where you left off; Continue watching on the Recent page
- Subtitles: embedded tracks, drag and drop, online search on OpenSubtitles, and
  sync to the audio (Quick sync built in, Deep sync with alass)
- Audio tracks, speed, zoom and fill, colour controls, volume boost, sleep timer,
  screenshots, mini player

**Music**
- Library from your folders: songs table, albums, artists, your own playlists (.m3u import)
- Queue, shuffle and repeat, gapless playback, ReplayGain, equalizer
- Synced lyrics from .lrc files or LRCLIB
- Album colours drawn from the cover art; a cover is drawn for albums without one

**Everywhere**
- Command palette (Ctrl+K) for songs, albums, artists, playlists and settings
- Back and forward history, keyboard shortcuts for everything
  ([docs/08-SHORTCUTS.md](docs/08-SHORTCUTS.md)), media keys and OS media controls
- Light and dark themes; the video player stays dark
- No accounts needed, no telemetry. Your files stay on your machine.

## Install

Download from [Releases](https://github.com/Xdashio/lume-player/releases). Each release
lists checksums in `SHA256SUMS`.

| System | Download | How |
|--------|----------|-----|
| Windows 10 and 11 (64-bit) | `Lume-Setup-<version>-x64.exe` | Run it. Installs for you only, no admin needed. Ticking the file types box adds Lume to "Open with" for video and music files. |
| Windows, no install | `Lume-<version>-x64-portable.zip` | Unzip anywhere and run `lume.exe`. |
| Ubuntu, Debian, Mint (22.04 or newer) | `lume_<version>_amd64.deb` | `sudo apt install ./lume_<version>_amd64.deb`. It carries its own libmpv. |
| Other Linux (x64) | `Lume-<version>-x86_64.AppImage` | `chmod +x Lume-*.AppImage`, then run it. It carries its own libmpv. |

macOS builds are not available yet (see [docs/13-MACOS-SETUP.md](docs/13-MACOS-SETUP.md)).

## Build from source

You need Flutter (stable) and, on Linux, these packages (Ubuntu and Debian names):

```bash
sudo apt install clang cmake ninja-build pkg-config libgtk-3-dev libmpv-dev libsecret-1-dev
```

Then:

```bash
flutter pub get
flutter run -d linux                   # or -d windows
flutter build linux --release          # or windows
dart run tools/fetch_tools.dart        # adds alass and ffmpeg for subtitle sync
```

Packaging (`.deb`, AppImage, Windows installer and zip) and the release workflow are in
[docs/09-BUILD-RELEASE.md](docs/09-BUILD-RELEASE.md). Windows contributors: start with
[docs/12-WINDOWS-SETUP.md](docs/12-WINDOWS-SETUP.md).

For Intel hardware decoding on Linux, install `intel-media-va-driver` (newer chips) or
`i965-va-driver` (older ones).

## FAQ

**Windows says "Windows protected your PC".**
The installer isn't code-signed yet, so SmartScreen warns about it. Choose
**More info**, then **Run anyway**. You can check the file against `SHA256SUMS` first.

**Online subtitle search stopped finding or downloading.**
OpenSubtitles limits how many subtitles each user can download per day. Sign in to a
free OpenSubtitles account in Settings, Accounts to get your own allowance, or add your
own API key there. Local and embedded subtitles always work.

**Video flickers or shows scratches.**
Set Settings, Playback, Hardware decoding to Compatible, and if that doesn't help, Off.

**No lyrics show.**
Lume reads a `.lrc` file next to the song first, then asks LRCLIB online. Songs LRCLIB
doesn't know have no lyrics.

**Where are my settings and library kept?**
In your user data folder (`~/.local/share/io.github.xdashio.lume` on Linux,
`%APPDATA%` on Windows). Uninstalling leaves them, so a reinstall keeps your library.

## Contributing

Read [AGENTS.md](AGENTS.md) and [docs/README.md](docs/README.md) first. Work follows
[docs/11-ROADMAP.md](docs/11-ROADMAP.md).

## License

GPL-3.0-or-later ([LICENSE](LICENSE)). Third-party components are listed in
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and on the Licenses page in Settings, About.
