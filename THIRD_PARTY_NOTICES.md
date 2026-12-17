# Third-party notices

Lume Video Player is free software under GPL-3.0-or-later (ADR 0004). It
uses the programs and libraries below. Flutter and Dart packages list
their own licenses on the Licenses page in Settings → About.

Each section below shows on that page under its name.

## mpv (libmpv)

Lume plays video and music through libmpv, reached through the media_kit
packages.

- License: GPL-2.0-or-later, or LGPL-2.1-or-later for LGPL builds
- Source: https://github.com/mpv-player/mpv
- On Linux Lume uses the system's libmpv; on Windows the libmpv build
  that media_kit ships.

## FFmpeg

FFmpeg decodes inside libmpv, and Lume ships the `ffmpeg` and `ffprobe`
programs (6.1.1) for subtitle sync.

- License: GPL-3.0 for the bundled static programs (built with
  --enable-gpl --enable-version3); LGPL or GPL inside libmpv, by build
- Source: https://ffmpeg.org/download.html
- Static builds: https://github.com/eugeneware/ffmpeg-static/releases/tag/b6.1.1

## alass

Lume ships `alass-cli` 2.0.0 as a separate program for Deep subtitle sync.

- License: GPL-3.0
- Source: https://github.com/kaegi/alass

## Plus Jakarta Sans

The Plus Jakarta Sans typeface by The Plus Jakarta Sans Project Authors.

- License: SIL Open Font License 1.1 (full text below, from assets/fonts/OFL.txt)
- Source: https://github.com/tokotype/PlusJakartaSans

## Lucide icons

Icons from Lucide, through the lucide_icons_flutter package.

- License: ISC
- Source: https://github.com/lucide-icons/lucide

## GNU General Public License

The full text of GPL-3.0 is at https://www.gnu.org/licenses/gpl-3.0.txt,
GPL-2.0 at https://www.gnu.org/licenses/old-licenses/gpl-2.0.txt and
LGPL-2.1 at https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt.
