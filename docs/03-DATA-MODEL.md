# 03 — Data model

SQLite via **drift**. Single file `lume.db`. Schema version starts at 1; every change is
a drift migration with a test.

## Media key
Files are identified by `mediaKey` = OpenSubtitles **moviehash** (64-bit: file size +
first and last 64KB checksums, hex). Survives rename/move. Fallback if file < 128KB:
`sha1(path)`. Computed in an isolate; cached in `media_files`.

## Tables

### media_files — every file Lume has played
| Column | Type | Notes |
|--------|------|-------|
| media_key | TEXT PK | moviehash |
| path | TEXT | last known absolute path |
| size | INT | bytes |
| kind | TEXT | `video` / `audio` |
| title | TEXT? | from metadata or filename |
| duration_ms | INT? | |
| last_position_ms | INT | resume point |
| last_played_at | DATETIME? | |
| completed | BOOL | ≥95% watched |
| continue_hidden | BOOL | taken off Continue watching by hand; the next play clears it (schema 2) |

### video_folders — watched video folders (schema 3, V-06)
| Column | Type | Notes |
|--------|------|-------|
| id | INT PK | |
| path | TEXT UNIQUE | |
| added_at | DATETIME | |
| last_scan_at | DATETIME? | |

### video_items — videos found in the video folders (schema 3, V-06)
| Column | Type | Notes |
|--------|------|-------|
| id | INT PK | |
| path | TEXT UNIQUE | |
| folder_id | INT → video_folders | cascade |
| media_key | TEXT | joins `media_files` for progress |
| size, mtime | INT | rescans skip unchanged files |
| kind | TEXT | `movie` (has a year), `episode` (has season and episode), `other` |
| title | TEXT | clean title; the show for an episode |
| year, season, episode | INT? | from the file name or its folders |
| added_at | DATETIME | first found (Added lately) |

### media_prefs — per-file playback choices
| Column | Type | Notes |
|--------|------|-------|
| media_key | TEXT PK → media_files | |
| sub_track | TEXT? | mpv `sid` or external path |
| audio_track | INT? | mpv `aid` |
| sub_delay_ms | INT | default 0 |
| audio_delay_ms | INT | default 0 |
| speed | REAL? | null = global default |

### external_subtitles
| Column | Type | Notes |
|--------|------|-------|
| id | INT PK | |
| media_key | TEXT → media_files | |
| path | TEXT | local file |
| language | TEXT? | ISO 639-1 |
| source | TEXT | `sidecar` / `upload` / `opensubtitles` / `synced` |
| os_file_id | INT? | OpenSubtitles file id |
| created_at | DATETIME | |

### library_folders
| id INT PK | path TEXT UNIQUE | added_at DATETIME | last_scan_at DATETIME? |

### tracks — music library
| Column | Type | Notes |
|--------|------|-------|
| id | INT PK | |
| path | TEXT UNIQUE | |
| folder_id | INT → library_folders | cascade delete |
| mtime | INT | for incremental scan |
| title, artist, album_artist, album | TEXT | album_artist falls back to artist |
| album_id | INT → albums | |
| artist_id | INT → artists | |
| track_no, disc_no, year | INT? | |
| duration_ms | INT | |
| genre | TEXT? | |
| codec, sample_rate, bitrate | TEXT/INT? | display only |
| art_hash | TEXT? | cover cache key |
| has_embedded_lyrics | BOOL | |
| replaygain_track, replaygain_album | REAL? | dB |
| play_count | INT | |
| last_played_at | DATETIME? | |

### albums
| id | title | album_artist | year | art_hash | UNIQUE(title, album_artist) |

### artists
| id | name UNIQUE | art_hash? |

### playlists / playlist_items
| playlists: id, name, created_at, updated_at |
| playlist_items: id, playlist_id → playlists (cascade), track_id → tracks (cascade), position INT |

### queue_state — restore queue on launch
| id=1 | track_ids TEXT (JSON array) | index INT | position_ms INT | shuffle BOOL | repeat TEXT | played_at DATETIME? |

`played_at` (schema 4, UX-15): when music last played; a queue older than 24 hours comes back
hidden at launch.

### lyrics — cache
| Column | Type | Notes |
|--------|------|-------|
| track_id | INT PK → tracks | |
| synced | TEXT? | LRC text |
| plain | TEXT? | |
| source | TEXT | `embedded` / `lrc_file` / `lrclib` / `none` |
| fetched_at | DATETIME | `none` rows retried after 30 days |

### settings — key/value
`key TEXT PK, value TEXT (JSON)`. Typed access via `SettingsService`.

| Key | Default |
|-----|---------|
| `player.defaultSpeed` | 1.0 |
| `player.hwdec` | `"auto-safe"` |
| `player.volume` | 100 |
| `player.volumeMax` | 600 |
| `player.seekStepS` | 10 |
| `player.resume` | `"ask"` (`ask`/`always`/`never`) |
| `subs.enabled` | true |
| `subs.preferredLangs` | `["en"]` |
| `subs.style` | `{size:46,color:"#FFFFFF",border:0,box:true,bg:"#B3000000",pos:95,assOverride:false}` (P3-04; `bg` is `#AARRGGBB`) |
| `subs.autoLoadSidecar` | true |
| `audio.preferredLangs` | `["en"]` |
| `audio.device` | `"auto"` (mpv `audio-device`; `auto` follows the system default) |
| `audio.deviceDelays` | `{}` (`{outputId: {label, delayMs}}`, P2-05b) |
| `music.gapless` | true |
| `music.replaygain` | `"album"` (`off`/`track`/`album`) |
| `eq.enabled` / `eq.preset` / `eq.bands` / `eq.preamp` | false / `"Flat"` / `[0×10]` / 0 |
| `ui.miniPlayerBounds` | null |
| `ui.themeMode` | `"system"` (`system`/`dark`/`light`, P8-07, ADR 0005) |
| `ui.sidebarWidth` | `232` (200–320, D-04) |
| `ui.sidebarCollapsed` | `false` (D-04) |
| `ui.rightPanelWidth` | `340` (280–480, D-07) |
| `ui.songsTable` | `{"artist":180,"album":220,"compact":false}` (columns 120–360, D-09) |
| `ui.recentSearches` | `[]` (last 6 command palette searches, newest first, D-06) |
| `opensubtitles.username` | null (password/token → secure storage) |

## Secrets
OpenSubtitles JWT + password in `flutter_secure_storage`. Never in SQLite or logs.

## Scanning (music)
1. Walk folders in an isolate; filter by extension (mp3, flac, m4a, mp4, ogg, opus, wav, aiff, ape).
2. Skip files whose `mtime` is unchanged.
3. Read tags (`audio_metadata_reader`, no images) → upsert artist, album, track.
4. Extract cover once per album → `<appCache>/art`.
5. Delete tracks whose files vanished.
6. Emit progress to UI (`scanned / total`).

Notes (P5-01, `LibraryService` + `library_scanner.dart`):
- Runs on launch in the background and after a folder is added; a scan asked for during a scan runs once more after it.
- A folder that is missing (unplugged drive) is skipped and its tracks are kept; only files gone from a folder that was walked are deleted.
- Albums group by (album, album artist); album artist falls back to artist, then `Unknown Artist` / `Unknown Album`. Untagged files are titled by file name.
- MP3 tags are mapped from ID3 directly (TPE1 artist, TPE2 album artist), because the package's common view swaps them.
- Removing a folder deletes its tracks (cascade); albums and artists with no tracks left are removed. Play counts survive a rescan.
- Covers (P5-02, `cover_art.dart`): after a scan, each album whose tracks changed and that has no `art_hash` gets one look: the first embedded picture of its first tracks (front cover preferred), else `cover`/`folder`/`front`/`album` .jpg/.jpeg/.png in its folder. Saved as `<appCache>/art/<sha1 of source>.jpg`, longest side 512 px, in an isolate, with its colours beside it as `<sha1>.palette` (D-14); album and its tracks get the sha1. An album that has a cover keeps it; new tracks inherit it. `AlbumArt` widget shows it, or a placeholder.
- Known package limit: durations of low-rate MP3s (MPEG-2, 22/24 kHz) can be short; 44.1/48 kHz files are right.
