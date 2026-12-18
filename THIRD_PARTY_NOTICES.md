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
- The .deb uses the system's libmpv. The AppImage carries the build
  machine's libmpv (Ubuntu 22.04) and the libraries it needs; on Windows
  Lume ships the libmpv build that media_kit provides.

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
- Modified: Lume moves the vertical line metrics (ascent 951, descent 309,
  same line height) so text sits in the middle of its line box, beside icons.
  The glyphs are unchanged. Script: tools/balance_font_metrics.py.

## Phosphor icons

Icons from Phosphor (Regular and Fill fonts, from the phosphor_flutter 2.1.0 package),
bundled in assets/fonts.

- License: MIT
- Source: https://github.com/phosphor-icons/homepage

```
MIT License

Copyright (c) 2020-2021 Phosphor Icons

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

## Libraries in the Linux AppImage

The AppImage carries libmpv and the libraries it loads, copied from the
Ubuntu 22.04 build machine: FFmpeg's libraries, codec libraries (such as
x264, x265, dav1d, libvpx, opus, vorbis), libass, HarfBuzz, FriBidi,
FreeType, Lua and others. Each keeps its own free license (GPL, LGPL,
BSD, MIT or similar).

- Licenses and sources: the Ubuntu packages of the same names, listed at
  https://packages.ubuntu.com/jammy/ (each package's copyright file)
- The exact list is the AppImage's usr/lib folder.

## Microsoft Visual C++ runtime

The Windows installer and zip carry msvcp140.dll, vcruntime140.dll and
vcruntime140_1.dll, which Flutter apps need.

- License: Microsoft Visual C++ Redistributable license terms, which allow
  shipping these files with an app
- Source: part of Visual Studio; https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist

## GNU General Public License

The full text of GPL-3.0 is at https://www.gnu.org/licenses/gpl-3.0.txt,
GPL-2.0 at https://www.gnu.org/licenses/old-licenses/gpl-2.0.txt and
LGPL-2.1 at https://www.gnu.org/licenses/old-licenses/lgpl-2.1.txt.
