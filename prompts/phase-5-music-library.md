# Phase 5 — Music library

## P5-01 — Folders + scanner
```
Task P5-01, branch p5/01-scanner.
Read docs/03 (library_folders, tracks, albums, artists, Scanning).
- LibraryService: add/remove folder, scan in an isolate (incremental by mtime, removes
  vanished files), upserts artists/albums/tracks via audio_metadata_reader (no images).
- Progress stream (scanned/total). Rescan on launch in background.
- Tests: incremental, removal, album grouping (album_artist fallback).
```

## P5-02 — Cover art
```
Task P5-02, branch p5/02-cover-art.
- Extract cover once per album → <appCache>/art/<sha1>.jpg (resized 512px), set art_hash.
- Fallback: folder.jpg/cover.jpg in the album folder. Placeholder art widget.
```

## P5-03 — Library views
```
Task P5-03, branch p5/03-library-views.
Read docs/06 (Album card, Track row) and docs/07 (Music).
- Music route tabs: Songs (virtualized, sortable), Albums grid, Artists grid, Playlists (empty for now).
- First-run empty state + Add folder; scan progress in header; usable while scanning.
- Album detail and Artist detail with Play/Shuffle (playback wired in P6).
- Track context menu (actions may be TODO until P6).
```

## P5-04 — Search
```
Task P5-04, branch p5/04-search.
- Ctrl+F search across title/artist/album (SQL LIKE or FTS5), results grouped.
- Debounced 150ms. Tests for the query layer.
```
