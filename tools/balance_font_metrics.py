#!/usr/bin/env python3
"""Centres Plus Jakarta Sans's letters in their line box.

Plus Jakarta Sans ships with a tall ascent (1038/1000) and a short descent
(222), so Flutter puts the middle of every line box about 0.09 em above
the middle of the letters. An icon centred beside a label then sits 1 to
2 px higher than the words (docs/06 — Icons). This moves the same 1260
units of line height so that the box's middle lands halfway between the
x-height and cap-height middles: ascent 951, descent 309. Line heights,
and so every layout size, stay as they were; only where the letters sit
inside each line changes.

Run from the repository root after updating the fonts (needs fonttools):

    python3 tools/balance_font_metrics.py

The fonts are under the SIL Open Font License 1.1 (assets/fonts/OFL.txt),
which allows modified versions; Plus Jakarta Sans declares no Reserved
Font Name.
"""

import glob

from fontTools.ttLib import TTFont

ASCENT = 951
DESCENT = -309


def main() -> None:
    for path in sorted(glob.glob('assets/fonts/PlusJakartaSans-*.ttf')):
        font = TTFont(path)
        hhea, os2 = font['hhea'], font['OS/2']
        total = hhea.ascent - hhea.descent
        if total != ASCENT - DESCENT:
            raise SystemExit(f'{path}: line height {total}, expected 1260')
        hhea.ascent, hhea.descent = ASCENT, DESCENT
        os2.sTypoAscender, os2.sTypoDescender = ASCENT, DESCENT
        font.save(path)
        print(f'{path}: ascent {ASCENT}, descent {-DESCENT}')


if __name__ == '__main__':
    main()
