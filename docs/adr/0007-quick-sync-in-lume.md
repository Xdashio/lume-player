# ADR 0007 — Quick sync matched in Lume, alass kept for Deep sync

**Status:** Accepted · 2026-12-17 (amends ADR 0003)

## Context
Users reported Quick sync (alass `--no-splits`) not lining up a downloaded
subtitle for a full-length film. Weak points of the old path: it needed the
alass binary on every OS, a 2.5 h film could pass the 3 min limit, it always
listened to the first audio track, and it never refused a subtitle for another
cut, so a bad match moved every line wrongly.

## Options
1. Keep alass for both modes, raise the limit.
2. Bundle ffsubsync (Python): too heavy to ship with a desktop app.
3. Match in Lume the way ffsubsync does (speech detection + scoring every
   shift), with ffmpeg only reading the sound.

## Decision
Option 3 for Quick sync (`lib/services/audio_sync.dart`); alass stays for Deep
sync, which handles cuts and ad breaks. The matcher also tries the usual frame
rate ratios, listens to the playing track (centre channel on 5.1), drops the
encoder lead-in before 0:00, refuses fits that don't clearly stand out, and
logs each match. Limit raised to 10 min.

Measured here on made-up films with real speech (text to speech over music,
noise and loud bangs): 10 min and 2.5 h, shifts of +4.7 s and −23.4 s and
25↔23.976 fps all land within 0.03 s (0.07 s with extra loud noise); the
2.5 h film reads in ~25 s and matches in under 1 s; subtitles from another
film are refused.

## Consequences
- Quick sync needs only ffmpeg (ffprobe optional); Deep sync still needs alass.
- A subtitle for a different cut fails clearly and points to Deep sync.
- Speech detection is energy based; very quiet dialogue under loud music may
  still fail to match, and then says so instead of shifting wrongly.
