#!/usr/bin/env bash
# Generate the test media described in docs/10-TESTING.md ("Test media").
#
# Outputs (into $OUT, default <repo>/test-media — gitignored, never committed):
#   multi.mkv   30s testsrc video, 2 audio tracks (eng 5.1, jpn 2.0),
#               2 subtitle tracks (eng srt, fre ass)
#   offset.srt  the English subtitles shifted by +2s (sync test)
#   pgs.mkv     12s video + one HDMV PGS image subtitle track (sync must refuse)
#   album/*.flac  3 tagged tones for gapless/library tests
#
# Requires: ffmpeg (with libx264 + aac + flac), python3 + Pillow.
# Usage: tools/make_test_media.sh [output-dir]

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT="${1:-$ROOT/test-media}"
TMP="$OUT/.work"
FONT="${LUME_TEST_FONT:-/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf}"

die() { echo "make_test_media: $*" >&2; exit 1; }

command -v ffmpeg >/dev/null || die "ffmpeg not found"
command -v python3 >/dev/null || die "python3 not found"
python3 -c "import PIL" 2>/dev/null || die "Pillow not found (python3 -m pip install Pillow)"
[ -f "$FONT" ] || die "bold font not found at $FONT (set LUME_TEST_FONT)"

mkdir -p "$TMP" "$OUT/album"
echo "make_test_media: writing to $OUT"

# --------------------------------------------------------------------------
# Subtitle sources
# --------------------------------------------------------------------------
cat > "$TMP/eng.srt" <<'SRT'
1
00:00:01,000 --> 00:00:05,000
Lume test subtitle (English)

2
00:00:06,000 --> 00:00:10,000
Second cue - switch audio and subtitle tracks

3
00:00:12,000 --> 00:00:16,000
Third cue for offset and sync testing
SRT

# Same cues shifted +2s (docs/10: sync test target). Written straight to $OUT
# because it is a delivered artefact, not a scratch file.
python3 - "$TMP/eng.srt" "$OUT/offset.srt" <<'PY'
import re, sys

src, dst = sys.argv[1], sys.argv[2]
SHIFT = 2  # seconds

def shift(ts):
    h, m, rest = ts.split(":")
    s, ms = rest.split(",")
    total = int(h) * 3600 + int(m) * 60 + int(s) + SHIFT
    ms = int(ms)
    return f"{total // 3600:02d}:{total % 3600 // 60:02d}:{total % 60:02d},{ms:03d}"

lines = open(src, encoding="utf-8").read().splitlines()
out = []
for line in lines:
    m = re.match(r"^(\d\d:\d\d:\d\d,\d{3}) --> (\d\d:\d\d:\d\d,\d{3})$", line)
    out.append(f"{shift(m.group(1))} --> {shift(m.group(2))}" if m else line)
open(dst, "w", encoding="utf-8").write("\n".join(out) + "\n")
print(f"  offset.srt (+{SHIFT}s)")
PY

cat > "$TMP/fre.ass" <<'ASS'
[Script Info]
ScriptType: v4.00+
PlayResX: 1280
PlayResY: 720
ScaledBorderAndShadow: yes
WrapStyle: 0

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,DejaVu Sans,48,&H00FFFFFF,&H000000FF,&H00000000,&H80000000,0,0,0,0,100,100,0,0,1,2,0,2,20,20,40,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Dialogue: 0,0:00:02.00,0:00:06.00,Default,,0,0,0,,Sous-titre francais - reperage 1
Dialogue: 0,0:00:08.00,0:00:12.00,Default,,0,0,0,,Deuxieme signal pour la piste 2
ASS

# --------------------------------------------------------------------------
# multi.mkv - 2 audio + 2 subtitle tracks
# Distinct tone per channel/track so an active track is audible by ear.
# --------------------------------------------------------------------------
ffmpeg -hide_banner -loglevel error -y \
  -f lavfi -i "testsrc2=duration=30:size=1280x720:rate=24" \
  -f lavfi -i "aevalsrc=0.25*sin(440*2*PI*t)|0.25*sin(554*2*PI*t)|0.25*sin(659*2*PI*t)|0.25*sin(220*2*PI*t)|0.25*sin(880*2*PI*t)|0.25*sin(330*2*PI*t):c=5.1:d=30:s=48000" \
  -f lavfi -i "aevalsrc=0.25*sin(988*2*PI*t):c=stereo:d=30:s=48000" \
  -i "$TMP/eng.srt" \
  -i "$TMP/fre.ass" \
  -map 0:v -map 1:a -map 2:a -map 3:s -map 4:s \
  -c:v libx264 -preset ultrafast -pix_fmt yuv420p -crf 20 \
  -c:a:0 aac -c:a:1 aac \
  -c:s:0 srt -c:s:1 ass \
  -metadata:s:a:0 language=eng -metadata:s:a:0 title="English 5.1" \
  -metadata:s:a:1 language=jpn -metadata:s:a:1 title="Japanese 2.0 (Commentary)" \
  -metadata:s:s:0 language=eng -metadata:s:s:0 title="English" \
  -metadata:s:s:1 language=fre -metadata:s:s:1 title="Francais" \
  "$OUT/multi.mkv"
echo "  multi.mkv (2 audio, 2 subtitle)"

# --------------------------------------------------------------------------
# pgs.mkv - image subtitle track (docs/10: sync must refuse to touch it)
# Raw HDMV PGS built by the embedded generator below, then muxed with -c:s copy.
# --------------------------------------------------------------------------
python3 - "$TMP/pgs.sup" "$FONT" <<'PY'
import struct, sys
from PIL import Image, ImageDraw, ImageFont

out_path, font_path = sys.argv[1], sys.argv[2]

# Blu-ray HDMV segment types (libavcodec/pgssubdec.c enum).
PCS, PDS, ODS, END = 0x16, 0x14, 0x15, 0x80
VIDEO_W, VIDEO_H = 1280, 720


def rle_encode(rows, width):
    """Pack per-row palette runs into HDMV RLE."""
    out = bytearray()

    def emit(color, n):
        if color != 0:
            if n == 1:
                out.append(color)
            elif n < 64:
                out.extend((0x00, 0x80 | n, color))
            else:
                out.extend((0x00, 0x80 | 0x40 | ((n >> 8) & 0x3F), n & 0xFF, color))
        else:
            if n < 64:
                out.extend((0x00, n))
            else:
                out.extend((0x00, 0x40 | ((n >> 8) & 0x3F), n & 0xFF))

    for row in rows:
        x = 0
        while x < width:
            c = row[x]
            n = 1
            while x + n < width and row[x + n] == c:
                n += 1
            emit(c, n)
            x += n
        out.extend(b"\x00\x00")  # end of line
    return bytes(out)


def segment(stype, payload):
    return bytes([stype]) + struct.pack(">H", len(payload)) + payload


def packet(pts, seg):
    return b"PG" + struct.pack(">II", pts, 0) + seg


def render(text):
    font = ImageFont.truetype(font_path, 54)
    probe = ImageDraw.Draw(Image.new("L", (8, 8)))
    bbox = probe.textbbox((0, 0), text, font=font)
    w, h = bbox[2] - bbox[0] + 16, bbox[3] - bbox[1] + 16
    img = Image.new("L", (w, h), 0)
    ImageDraw.Draw(img).text((8 - bbox[0], 8 - bbox[1]), text, font=font, fill=255)
    px = img.load()
    return [[1 if px[x, y] > 127 else 0 for x in range(w)] for y in range(h)], w, h


def pcs(state, object_count, objects):
    p = struct.pack(">HH", VIDEO_W, VIDEO_H)   # video descriptor
    p += bytes([0x10])                          # frame rate (unused by decoder)
    p += struct.pack(">H", 1)                   # composition id
    p += bytes([(state & 0x3) << 6, 0x00, 0x00, object_count])
    for oid, win, cflag, x, y in objects:
        p += struct.pack(">H", oid) + bytes([win, cflag]) + struct.pack(">HH", x, y)
    return p


cues = [
    (1.0, 5.0, "Lume PGS test - cue one"),
    (6.0, 10.0, "Second cue: image subtitle"),
]
data = bytearray()
first = True
for start_s, end_s, text in cues:
    rows, w, h = render(text)
    x, y = (VIDEO_W - w) // 2, VIDEO_H - h - 80
    rle = rle_encode(rows, w)
    start, end = int(start_s * 90000), int(end_s * 90000)

    data += packet(start, segment(PCS, pcs(2 if first else 0, 1, [(1, 0, 0x40, x, y)])))
    data += packet(start, segment(PDS, bytes([0x00, 0x00, 0, 16, 128, 128, 0,
                                              1, 235, 128, 128, 255])))
    data += packet(start, segment(ODS,
                   struct.pack(">H", 1) + bytes([0x00, 0x80])
                   + (4 + len(rle)).to_bytes(3, "big")
                   + struct.pack(">HH", w, h) + rle))
    data += packet(start, segment(END, b""))
    # Hide: a PCS with object_count=0 ends the previous display set.
    data += packet(end, segment(PCS, pcs(0, 0, [])))
    data += packet(end, segment(END, b""))
    first = False

open(out_path, "wb").write(data)
print(f"  pgs.sup ({len(data)} bytes, {len(cues)} cues)")
PY

ffmpeg -hide_banner -loglevel error -y \
  -f lavfi -i "testsrc2=duration=12:size=1280x720:rate=24" \
  -i "$TMP/pgs.sup" \
  -map 0:v -map 1:s \
  -c:v libx264 -preset ultrafast -pix_fmt yuv420p -crf 20 \
  -c:s copy \
  -metadata:s:s:0 language=eng -metadata:s:s:0 title="English (PGS)" \
  "$OUT/pgs.mkv"
echo "  pgs.mkv (image subtitle)"

# --------------------------------------------------------------------------
# album/*.flac - 3 tagged tones for gapless + library tests
# --------------------------------------------------------------------------
i=0
while IFS='|' read -r file title freq track; do
  # -nostdin: without it ffmpeg eats the heredoc lines as keyboard input,
  # which silently corrupts the fields read on the next iteration.
  ffmpeg -nostdin -hide_banner -loglevel error -y \
    -f lavfi -i "sine=frequency=$freq:duration=4:sample_rate=44100" \
    -c:a flac -sample_fmt s16 \
    -metadata title="$title" \
    -metadata artist="Lume Tests" \
    -metadata album="Test Album" \
    -metadata track="$track" \
    -metadata date="2026" \
    -metadata genre="Test" \
    "$OUT/album/$file"
  i=$((i + 1))
done <<'ALBUM'
01 - First Light.flac|First Light|440|1/3
02 - Second Light.flac|Second Light|554.37|2/3
03 - Third Light.flac|Third Light|659.25|3/3
ALBUM
echo "  album/ ($i flac files)"

rm -rf "$TMP"
echo "make_test_media: done -> $OUT"
