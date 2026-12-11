# Phase 4 — Online subtitles & sync

## P4-01 — OpenSubtitles client
```
Task P4-01, branch p4/01-os-client.
Read docs/05 (OpenSubtitles) fully.
- data/api/opensubtitles_client.dart with dio: login (uses returned base_url), search by
  hash, search by query, download, logout. Headers per 05; Api-Key from
  --dart-define OS_API_KEY or user override in settings.
- Token/password in flutter_secure_storage only. Never log secrets.
- Error mapping (401, quota, 429 backoff, offline) to LumeError.
- Tests with a dio mock adapter for every row in the 05 Errors table.
```

## P4-02 — Filename parser
```
Task P4-02, branch p4/02-filename-parser.
Read docs/10 (Filename parser cases).
- Pure parser → {title, year?, season?, episode?}; tests for all listed cases + 10 more.
```

## P4-03 — Online subtitles UI
```
Task P4-03, branch p4/03-online-subs-ui.
Read docs/05 (Flow) and docs/06 (Language list row), docs/07 (Find online subtitles).
- SubtitleService.searchOnline: hash first, fallback query; 24h cache per mediaKey.
- Subtitles page: languages with counts + search box filter → results page → download,
  save to <appSupport>/subtitles/<mediaKey>/, load + select, toast with remaining quota.
- Loading, empty, offline and quota states.
```

## P4-04 — Accounts settings
```
Task P4-04, branch p4/04-accounts.
- Settings → Accounts: OpenSubtitles sign in/out, username shown, remaining downloads,
  advanced "use my own API key". (Minimal settings screen section is fine; full screen is P8-02.)
```

## P4-05 — Bundled tools
```
Task P4-05, branch p4/05-fetch-tools.
Read docs/09 (Bundled tools) and docs/adr/0003.
- tools/fetch_tools.dart: download pinned alass-cli + ffmpeg/ffprobe for the current OS,
  verify SHA256, place in the build's tools/ dir. Document versions in docs/09.
- ToolLocator service: bundled path → PATH fallback (dev). Tests for resolution order.
```

## P4-06 — Sync to audio
```
Task P4-06, branch p4/06-sync.
Read docs/05 (alass → SyncService flow) and docs/07 (Sync to audio states).
- SyncService: refuse image subs; extract embedded text subs with ffmpeg; run alass
  quick (--no-splits) or deep; env ALASS_FFMPEG_PATH/ALASS_FFPROBE_PATH; cancel; 3-min timeout.
- On success: load synced file, sub-delay 0, external_subtitles row (source=synced),
  toast with computed shift. Failure → toast with Deep sync / Adjust manually.
- Wire Start sync + Deep sync on the Sync page.
- Test with tools/make_test_media.sh offset.srt (+2s) → result within ±0.2s.
```
