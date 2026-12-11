# 02 — Architecture

## Big picture
```
┌──────────────────────── Flutter app (Dart) ────────────────────────┐
│ Presentation   screens, panels, widgets (read providers only)       │
│ Application    Riverpod controllers / state (PlayerController, …)   │
│ Services       PlayerService · LibraryService · SubtitleService ·   │
│                LyricsService · SyncService · MediaSessionService ·  │
│                SettingsService                                     │
│ Data           drift (SQLite) · secure storage · filesystem · dio   │
└───────┬───────────────┬──────────────┬──────────────┬──────────────┘
        │ FFI           │ process      │ HTTPS        │ platform
     libmpv          alass-cli      OpenSubtitles   MPRIS / SMTC /
   (media_kit)      (+ ffmpeg)        LRCLIB        Now Playing
```
**No backend.** Everything runs on the user's machine.

## Layers & rules
| Layer | Holds | May depend on |
|-------|-------|---------------|
| presentation | Widgets, screens, panels | application |
| application | Riverpod Notifiers, immutable state (freezed) | services, domain |
| services | Side effects, one per concern | data, platform |
| data | Repositories, drift DAOs, API clients | packages |
| domain | Plain models, `Result`, `LumeError` | nothing |

Widgets never import services. Only `PlayerService` touches media_kit / mpv.

## Folder structure
```
lib/
  main.dart                 # bootstrap: MediaKit.ensureInitialized, window, single instance
  app.dart                  # MaterialApp.router, theme, shortcuts scope
  core/
    theme/tokens.dart       # design tokens (06)
    theme/theme.dart
    router.dart             # go_router
    result.dart, errors.dart
    isolates.dart           # compute helpers
  data/
    db/database.dart        # drift schema (03)
    db/daos/*.dart
    api/opensubtitles_client.dart
    api/lrclib_client.dart
    secure_store.dart
  services/
    player_service.dart
    library_service.dart
    subtitle_service.dart
    sync_service.dart        # alass
    lyrics_service.dart
    media_session/           # media_session_service.dart + linux/windows/macos impls
    settings_service.dart
    file_hash.dart           # OpenSubtitles moviehash
  features/
    home/ video_player/ subtitles/ playback_panel/ music_library/
    now_playing/ queue/ playlists/ equalizer/ lyrics/ settings/ mini_player/
      each: application/ presentation/ (data/ if feature-only)
  l10n/app_en.arb
test/  integration_test/
tools/                      # bundle scripts (alass/ffmpeg fetch), icon gen
```

## Key packages
| Need | Package |
|------|---------|
| Playback | media_kit, media_kit_video, media_kit_libs_video |
| State | flutter_riverpod + riverpod_generator, freezed |
| Routing | go_router |
| DB | drift + sqlite3_flutter_libs |
| Window | window_manager (mini-player, always-on-top, fullscreen) |
| Single instance | windows_single_instance / unix socket in `main.dart` |
| Files | file_selector, desktop_drop |
| Tags/art | audio_metadata_reader |
| HTTP | dio |
| Secrets | flutter_secure_storage (OpenSubtitles token) |
| Media controls | flutter_media_session (Win/mac), anni_mpris_service (Linux) |
| Paths | path_provider |

Verify each package's latest version and desktop support when adding it.

## One player, two modes
A single `PlayerService` owns **one** media_kit `Player`. Mode is derived from the media:
- **Video mode** — file has a video track → video screen.
- **Music mode** — audio-only → mini bar / Now Playing; `vid=no`.

Starting a video pauses music (and vice versa) — no two players at once.

## State flow
```
mpv events → PlayerService streams → PlayerController (state) → widgets
user action → widget → controller method → PlayerService → mpv
```
`PlayerState` (freezed): media, position, duration, buffered, playing, volume, muted,
speed, tracks (audio/sub), selected ids, subDelay, colors, zoom, eq, sleepTimer.
Fields join `PlayerState` in the phase that builds them: colors, zoom
and sleepTimer with the panel (phase 2), eq with music playback (phase 6). `muted` is
held by the controller because mpv's `mute` has no engine event.
`PlayerController` is a Riverpod `Notifier<PlayerState>` and is the only thing that calls
`PlayerService`; it never touches the engine. Position updates are throttled to 4/s for
UI; seek bar uses its own local drag state.

## Threading
- UI isolate: widgets + controllers.
- media_kit runs mpv on native threads; events arrive async.
- Library scan, hashing, LRC parsing: `Isolate.run`.
- alass: separate OS process with cancel support.

## Errors
`Result<T, LumeError>`; `LumeError` = `{code, message, cause}` with codes like
`fileNotFound`, `unsupportedFormat`, `network`, `rateLimited`, `quotaExceeded`,
`syncFailed`, `noSubtitleSelected`. Controllers map errors to toasts (06 → Toast).

## Persistence locations
| What | Where |
|------|-------|
| SQLite db | `<appSupport>/lume.db` |
| Downloaded subtitles | `<appSupport>/subtitles/<mediaKey>/` |
| Synced subtitles | same folder, suffix `.synced.srt` |
| Cover art cache | `<appCache>/art/<sha1>.jpg` |
| Lyrics cache | db table `lyrics` |
| Screenshots | `<Pictures>/Lume/` |
| Logs | `<appSupport>/logs/lume.log` (rotating 5×1MB) |
