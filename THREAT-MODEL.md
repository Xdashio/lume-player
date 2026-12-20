# Threat model: Lume
<!-- threat-model-format: 1 -->

> Draft written from the code and docs at commit efbcd13 for the owners to correct.
> Entries marked `(assumed)` are not stated anywhere in the repository.
> A source review against this model at efbcd13 (security-audit skill, static, no code run)
> found no vulnerabilities; invariants I1-I6 hold. OSV listed no advisory for the 156
> public locked packages.

## System
Lume is a local-first desktop video and music player for Windows, Linux and macOS
(Flutter + media_kit/libmpv). It runs as the signed-in user and ships as an Inno Setup
installer and portable zip (Windows), AppImage/Flatpak/.deb (Linux) and a .dmg (macOS).
Its only network calls are OpenSubtitles and LRCLIB (docs/05). It starts bundled
alass-cli, ffmpeg and ffprobe for subtitle sync. `test/`, `integration_test/`, `tools/`
(build and packaging scripts), `prompts/` and the design PNGs do not ship.

## Principals
- P1 Local user: runs Lume and picks files. Controls: everything in the UI, settings, their own API key and account. Trusted for: all of Lume's data.
- P2 Media author: whoever made a video, audio, subtitle, lyrics or playlist file the user opens (downloaded from anywhere). Controls: file names, paths inside playlists, tags, cover art, subtitle and LRC text. Trusted for: nothing.
- P3 Network service or network attacker: OpenSubtitles and LRCLIB responses, and anyone who can answer in their place. Controls: JSON fields, download links, file names, subtitle bytes, lyrics text. Trusted for: nothing beyond the data asked for (HTTPS is the control).
- P4 Other local process or user on the same machine: can reach the single-instance named pipe (Windows) or unix socket (Linux/macOS). Controls: the arguments sent there. Trusted for: nothing (assumed).
- P5 Release supply chain: the URLs that `tools/fetch_tools.dart` downloads bundled tools from. Trusted for: the binaries whose SHA-256 is pinned.

## Assets
- A1 OpenSubtitles credentials: login token, password and the user's own API key in secure storage (`lib/data/secure_store.dart`).
- A2 Code execution as the user: Lume starts processes (alass, ffmpeg, explorer/xdg-open/open).
- A3 User files: the library database, playlists, synced subtitles and downloaded files written by Lume; files that must not be overwritten or deleted.
- A4 Privacy: which files the user plays; Lume sends nothing beyond the two integrations (AGENTS.md rule 4).
- A5 Availability of the app on a crafted file (hang, crash loop at start-up from saved state).

## Wanted
- W1 A crafted media, subtitle, LRC or playlist file (P2) that makes Lume write, overwrite or delete a file outside the folder it means to, or start a program. Where: S1, S3, S4. Why: the main attacker of a media player.
- W2 A network response (P3) that writes outside the subtitles folder, sends credentials to another host, or plants a file that later runs. Where: S2. Why: the only remote input.
- W3 Arguments from another local process (P4) that make Lume act on a path or URL the user did not choose in a way that matters (run, overwrite, leak). Where: S5. (assumed)
- W4 Credentials (A1) written to logs, the database, crash output or sent to a host other than OpenSubtitles. Where: S2, S6.
- W5 A tool or binary picked up from a writable place (PATH, working directory) instead of the bundled one. Where: S4, S7.

## Not wanted
(none stated by the owners yet)

## Validation
- V1 A finding names the file the attacker supplies (P2), the response (P3) or the message (P4), and the line where Lume acts on it.
- V2 Tests run with `flutter test --exclude-tags golden`; services are tested with fakes (mocktail), so a regression test for a fix is expected (AGENTS.md).

## Surfaces
### S1 Opening and parsing local files
- paths: `lib/features/open_files/**`, `lib/features/playlists/**`, `lib/services/library_scanner.dart`, `lib/services/video_scanner.dart`, `lib/services/cover_art.dart`, `lib/services/art_palette.dart`, `lib/services/lrc.dart`, `lib/features/subtitles/**`
- reached by: P1, P2
- input: file paths, M3U/M3U8 entries (relative, absolute, `file://`), audio tags and embedded images, subtitle and LRC text.
- controls: playlist entries are resolved to paths in `lib/features/playlists/data/m3u.dart`; tags are read off the UI isolate.
- sinks: libmpv playback, the drift database, files written next to the media (`*.synced.<ext>`).

### S2 OpenSubtitles and LRCLIB
- paths: `lib/data/api/**`, `lib/services/subtitle_service.dart`, `lib/services/lyrics_service.dart`, `lib/data/secure_store.dart`
- reached by: P3
- input: search results, `link` and `file_name` of a download, `base_url` after login, subtitle bytes, lyrics text.
- controls: the download link must be https with a host (`OpenSubtitlesClient.download`, `fetch`); the saved name is built from `fileId`, a language that matches `^[a-z]{2,3}$` and an allow-listed extension (`SubtitleService.savedFileName`); the login `base_url` is kept only for an OpenSubtitles host (`_apiHost`); the file download sends no key or token.
- sinks: files under `<appSupport>/subtitles/<mediaKey>/`, secure storage, the UI.

### S3 Subtitle sync with bundled tools
- paths: `lib/services/sync_service.dart`, `lib/services/audio_sync.dart`, `lib/services/tool_locator.dart`, `lib/features/subtitles/**`
- reached by: P1, P2 (file names and contents)
- input: video and subtitle paths and names, embedded subtitle streams.
- controls: processes start with an argument list, not a shell (`Process.start`).
- sinks: alass, ffmpeg and ffprobe processes; the synced file next to the subtitle.

### S4 Shell helpers
- paths: `lib/core/link_opener.dart`, `lib/features/home/data/file_manager.dart`, `lib/services/audio_output.dart`, `lib/services/audio_output_windows.dart`
- reached by: P1, P2 (paths of opened files)
- input: a URL or a file path.
- controls: argument lists, no shell.
- sinks: `explorer`, `open`, `xdg-open`, `pactl`-style audio tools.

### S5 Single instance
- paths: `lib/features/open_files/data/single_instance.dart`, `lib/main.dart`, `windows/runner/**`
- reached by: P4
- input: a list of strings (paths) sent to the pipe `lume-player` or the socket `lume-$USER.sock`.
- controls: non-string items are dropped; the socket lives in `XDG_RUNTIME_DIR` when set, else the temp folder.
- sinks: the same open-files flow as S1.

### S6 Logs and settings
- paths: `lib/services/logging_service.dart`, `lib/services/settings_service.dart`, `lib/data/**`
- reached by: P1
- input: values the app logs and stores.
- sinks: `logs/lume.log`, `lume.db`, settings files.

### S7 Build and release
- paths: `tools/**`, `windows/**`, `linux/**`, `macos/**`, `.github/**`
- reached by: P5
- input: downloaded tool archives.
- controls: SHA-256 pinned per asset in `tools/fetch_tools.dart` (alass for macOS and Linux arm64 is built with `cargo install` and not checksummed, docs/09).
- sinks: the shipped `tools/` folder.

## Invariants
- I1 A downloaded subtitle is written only under `<appSupport>/subtitles/<mediaKey>/` with a name Lume builds (`SubtitleService.savedFileName`).
- I2 Subtitle files are fetched only over https, and the API key and token are never sent to the file host (`OpenSubtitlesClient.fetch`).
- I3 The login `base_url` is stored only for an OpenSubtitles host (`OpenSubtitlesClient._apiHost`).
- I4 External programs are started with argument lists, never through a shell (`sync_service.dart`, `link_opener.dart`, `file_manager.dart`).
- I5 Bundled tool archives match a pinned SHA-256 before they are unpacked (`tools/fetch_tools.dart`).
- I6 The token, password and API key live only in secure storage (docs/05).
