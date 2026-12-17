# 05 — Integrations

The only external systems in v1. All network calls are user-triggered or cached.
Every request sends `User-Agent: Lume v<version> (+https://github.com/<org>/lume-player)`.

---

## OpenSubtitles (REST v1)
Base: `https://api.opensubtitles.com/api/v1` · Docs: https://opensubtitles.stoplight.io

### Keys & accounts
- **API key:** Lume registers one *consumer* key. Injected at build time
  (`--dart-define=OS_API_KEY=…` from a CI secret), never committed. Users can paste
  their own key in Settings (overrides).
- **User login (optional):** anonymous = 5 downloads/day; free account = 20/day;
  VIP = up to 1000/day. Settings → "Sign in to OpenSubtitles".
- Store token/password in secure storage only.

### Headers
`Api-Key: <key>` · `User-Agent: Lume v1.0.0` · `Authorization: Bearer <jwt>` (if logged in) ·
`Content-Type: application/json` (POST).

### Endpoints we use
| Call | Request | Use |
|------|---------|-----|
| Login | `POST /login {username,password}` | → `token`, `base_url`, `user.allowed_downloads`. Use returned `base_url` for later calls (VIP host). |
| Search | `GET /subtitles?moviehash=<hash>&languages=<csv>` | primary, exact file match |
| Search (fallback) | `GET /subtitles?query=<title>&year=&season_number=&episode_number=` | parse title from filename |
| Download | `POST /download {file_id}` | → `link`, `remaining`, `reset_time`. Fetch `link` within its expiry. |
| Logout | `DELETE /logout` | |

### Flow
1. Compute moviehash (isolate). Search by hash (no language filter) → results.
2. If 0 results → parse filename (`Title.Year`, `SxxEyy`) → query search.
   Parser: `parseFileName` in `lib/core/filename_parser.dart` (P4-02) → title, year,
   season, episode; also `2x05`, `Season 2 Episode 10`, `[Group] Show - 05`, `(1968)`.
3. Group results by language → UI list "English 125 › Arabic 44 › …"; within a language
   sort hash-matches first, then by `download_count`.
4. User picks → `POST /download` → GET link → save to
   `<appSupport>/subtitles/<mediaKey>/<file_id>.<lang>.<ext>` → `sub-add` → row in
   `external_subtitles` (source `opensubtitles`, language, `os_file_id`). The language
   sits before the extension so the track is labelled like any sidecar ("English —
   external"). A file already saved is loaded again without using a download.
5. Show remaining quota after download.

Code (P4-03): `SubtitleService` in `lib/services/subtitle_service.dart` (search, 24h
cache, download and save) and `OnlineSubtitles` in
`lib/features/video_player/application/online_subtitles.dart` (results for the video
playing; download, load and select). Only the first page of results is fetched.
Search online (typed title) uses `searchTitle`; year, season and episode from the file
name are sent only while the title is the one parsed from it.

### Errors
| Status | Meaning | UI |
|--------|---------|----|
| 401 | bad key/token | "Sign in again" |
| 406 / 403 with quota message | daily quota used | "Download limit reached. Resets at <time>. Sign in for more." |
| 429 | rate limited | backoff 1s→2s→4s, max 3 tries |
| network | offline | "You're offline" |

Cache search results per mediaKey for 24h (in memory + table optional).

### Client (`lib/data/api/opensubtitles_client.dart`, P4-01)
- Methods: `login`, `logout`, `searchByHash`, `searchByQuery`, `download` (link +
  remaining) and `fetch` (gets the file behind the link, sending no key or token).
- Key: the user's own key in secure storage, else `OS_API_KEY`. No key →
  `missingApiKey`, no request sent.
- Secure storage holds token, username, password and the login `base_url`
  (accepted only for `*.opensubtitles.com`). Nothing logs requests; errors carry no headers.
- Search params are sent sorted and lowercase, without empty values.
- A 401 with a saved token signs in again once with the saved password and retries;
  if that fails the session is cleared ("Sign in again"), username kept.
- 403 without a quota message → `unauthorized`; other non-2xx → `unknown`.
- Account (P4-04): `userInfo` (`GET /infos/user`, needs a sign-in: allowed,
  used and remaining downloads, level, VIP), `storedUsername`, `keySource`
  (own / built in / none), `ownApiKey`, `setOwnApiKey` (trimmed; 8–128 of
  `A-Z a-z 0-9 _ -`, blank removes it) and `removeOwnApiKey`. A save that finds
  no keychain fails with `cause: KeychainUnavailable`.

---

## LRCLIB (synced lyrics)
Base: `https://lrclib.net/api` · free, no key.

| Call | Request |
|------|---------|
| Exact | `GET /get?track_name=&artist_name=&album_name=&duration=<sec>` → 200 / 404 |
| Search | `GET /search?track_name=&artist_name=` → array |

Lookup order for a track (`LyricsService`):
1. Embedded lyrics tag (if LRC-formatted → synced, else plain).
2. Sidecar `<file>.lrc` next to the audio file.
3. LRCLIB `/get` (duration must be within ±2s).
4. LRCLIB `/search` → best match on artist + title + duration ±2s.
5. Cache result in `lyrics` table, including `none` (retry after 30 days).

Use `syncedLyrics` if present, else `plainLyrics`. `instrumental: true` → show "Instrumental".
Parse LRC in an isolate: `[mm:ss.xx]` lines, multiple stamps per line, `[offset:±ms]`.

As built (P7-01): `lib/data/api/lrclib_client.dart`, `lib/services/lrc.dart`,
`lib/services/lyrics_service.dart`.
- User-Agent `Lume v<version> (https://github.com/Xdashio/lume-player)`, as LRCLIB asks.
- Sidecar names tried: `song.lrc` and `song.mp3.lrc` (also `.LRC`); UTF-8, UTF-16
  with BOM, else Latin-1.
- `/get` is skipped when the track has no artist, album or duration; `/search`
  matches title and artist ignoring case, accents and extras like "(Remastered)".
  Synced beats plain, then the closer duration.
- Cache: an instrumental is stored as source `lrclib` with no text. A cached
  `none` still checks the embedded tag and sidecar each time (cheap); only LRCLIB
  waits 30 days. When LRCLIB can't be reached nothing is cached, so Retry works
  at once. `lyricsFor(track, retry: true)` skips the cache.
- LRC: `[mm:ss]`, `.x`/`.xx`/`.xxx` or `:xx` fractions, `[h:mm:ss.xx]`, enhanced
  `<mm:ss.xx>` word stamps stripped, malformed lines skipped.

---

## alass (subtitle sync to audio)
Bundled binaries (see 09): `alass-cli`, `ffmpeg`, `ffprobe` under `<app>/tools/`.
alass needs ffmpeg/ffprobe; pass their paths via env `ALASS_FFMPEG_PATH`,
`ALASS_FFPROBE_PATH`. `ToolLocator` finds them: bundled `tools/` first, then `PATH`
(dev); `alassEnvironment()` builds these variables.

### SyncService flow
1. Requires a selected **text** subtitle. Image subs (PGS/VobSub) → "Can't auto-sync
   image subtitles. Use the offset buttons."
2. Embedded text sub → extract first (`n` = mpv's `track-list/N/ff-index`, the
   stream's index in the file):
   `ffmpeg -y -nostdin -i <video> -map 0:<n> -c:s srt <tmp>.srt`
3. Run:
   `alass-cli <video> <sub.srt> <out.synced.srt> --no-splits` (Quick sync, default)
   Deep sync = same without `--no-splits` (handles ad breaks / cut differences).
   Output: `<appSupport>/subtitles/<mediaKey>/<stem>.synced.<ext>` (embedded:
   `<video stem>.synced.srt`); syncing a synced file again replaces it.
   Temp files are always removed.
4. On success: `sub-add <out> select`, set `sub-delay 0`, save row
   (`source=synced`), compute shift = first cue start (new − old) → toast
   "Subtitles shifted by +1.2s".
5. Show progress spinner with Cancel (kills process). Timeout 3 min.
6. Non-zero exit → `syncFailed` toast with "Try Deep sync" / "Adjust manually".

---

## OS media controls
`MediaSessionService` interface; one impl per OS:

| OS | API | Package |
|----|-----|---------|
| Linux | MPRIS over D-Bus | `anni_mpris_service` (or `dbus` directly) |
| Windows | SMTC | `flutter_media_session` |
| macOS | MPNowPlayingInfoCenter + MPRemoteCommandCenter | `flutter_media_session` |

Publish: title, artist, album, art (file URI / bytes), duration, position, playing.
Handle: play, pause, toggle, next, previous, seek, stop.
Media keys work through these APIs on all three OSes. Active for music **and** video.
Re-check package versions; if Linux support lands in `flutter_media_session`, use it
everywhere and drop `anni_mpris_service` (ADR).
