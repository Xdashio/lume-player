#!/usr/bin/env python3
"""Exports the app icon from assets/branding/lume-mark.svg (P9-01, docs/06).

Run from the repo root after changing the mark:

    python3 tools/make_icons.py

Needs cairosvg and Pillow (pip install cairosvg pillow). Writes:

- assets/branding/icons/lume-<size>.png  16 to 1024 px, for Linux packages
- windows/runner/resources/app_icon.ico   16 to 256 px
- macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_<size>.png
- assets/branding/lume.icns               for the macOS dmg

macOS icons sit on Apple's grid: the tile is 824 of 1024 px with a clear
margin, so Lume lines up with other Dock icons. Windows and Linux use the
whole square.
"""

import io
import pathlib

import cairosvg
from PIL import Image

ROOT = pathlib.Path(__file__).resolve().parent.parent
SOURCE = ROOT / "assets/branding/lume-mark.svg"
LINUX_SIZES = [16, 24, 32, 48, 64, 128, 256, 512, 1024]
ICO_SIZES = [16, 24, 32, 48, 64, 128, 256]
MAC_SIZES = [16, 32, 64, 128, 256, 512, 1024]
MAC_TILE = 824 / 1024


def render(size: int) -> Image.Image:
    """The mark on its tile, size x size, drawn from the SVG at that size."""
    png = cairosvg.svg2png(
        url=str(SOURCE), output_width=size, output_height=size
    )
    return Image.open(io.BytesIO(png)).convert("RGBA")


def mac(size: int) -> Image.Image:
    """The tile at Apple's grid size, centred on a clear square."""
    tile = max(1, round(size * MAC_TILE))
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    offset = (size - tile) // 2
    out.paste(render(tile), (offset, offset))
    return out


def main() -> None:
    icons = ROOT / "assets/branding/icons"
    icons.mkdir(parents=True, exist_ok=True)
    for size in LINUX_SIZES:
        render(size).save(icons / f"lume-{size}.png", optimize=True)

    ico = ROOT / "windows/runner/resources/app_icon.ico"
    # Each size drawn from the SVG, not scaled down from the largest.
    frames = [render(size) for size in ICO_SIZES]
    frames[-1].save(
        ico,
        format="ICO",
        sizes=[(s, s) for s in ICO_SIZES],
        append_images=frames[:-1],
    )

    appicon = ROOT / "macos/Runner/Assets.xcassets/AppIcon.appiconset"
    for size in MAC_SIZES:
        mac(size).save(appicon / f"app_icon_{size}.png", optimize=True)
    mac(1024).save(ROOT / "assets/branding/lume.icns", format="ICNS")


if __name__ == "__main__":
    main()
