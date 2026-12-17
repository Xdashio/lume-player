# ADR 0006 · One media session package on all three OSes

**Status:** Accepted · 2026-12-14

## Context
docs/05 planned two packages for OS media controls: `anni_mpris_service` for MPRIS
on Linux and `flutter_media_session` for SMTC (Windows) and Now Playing (macOS),
and asked to switch to one package once `flutter_media_session` supported Linux.

`flutter_media_session` 3.3.x now ships a native Linux plugin that registers MPRIS
over D-Bus (`org.mpris.MediaPlayer2` and `.Player`: Play, Pause, PlayPause, Stop,
Next, Previous, Seek, SetPosition, metadata with art, CanGoNext and the rest).
Keeping `anni_mpris_service` as well would mean two MPRIS code paths, and the
Linux build would register the unused plugin anyway.

## Options
1. Keep both packages as planned.
2. Use `flutter_media_session` everywhere and drop `anni_mpris_service`.
3. Talk to D-Bus directly with the `dbus` package.

## Decision
Option 2. `PlatformMediaSessionService` wraps `flutter_media_session` on Linux,
Windows and macOS. `anni_mpris_service` is not a dependency.

## Consequences
- One implementation and one set of tests for the session service.
- On Linux the bus name is `org.mpris.MediaPlayer2.io.github.xdashio.lume.instance<pid>`
  (the plugin adds the instance suffix), with Identity "Lume" and DesktopEntry
  `io.github.xdashio.lume`. `playerctl -p io.github.xdashio.lume` finds it.
- MPRIS `Seek` (relative) is worked out by the plugin from the last position Lume
  published, which is at most a second old.
- Windows and macOS behaviour depends on the same package as before; still to be
  checked on those machines.
- AGENTS.md's stack line still names `anni_mpris_service`; it should drop it next
  time that file is edited.
