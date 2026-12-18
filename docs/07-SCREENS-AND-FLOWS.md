# 07 — Screens & flows

## Navigation map
```
App shell (sidebar: Watch · Listen · Playlists · Settings, D-04)
├── Home ............ Recent: continue watching, the rest; first run welcome
├── Video player .... full window, own route, hides the sidebar
│     └── Panel pages (see below)
├── Music
│     ├── Songs · Albums · Artists · Playlists  (sections, picked in the sidebar)
│     ├── Album detail · Artist detail · Playlist detail
│     ├── Now Playing (overlay, art + lyrics + queue)
│     └── Equalizer (dialog)
├── Settings ........ Playback · Subtitles · Audio & music · Library · Accounts · Appearance & about
└── Mini-player ..... separate small window mode
```
Music **mini bar** stays at the bottom of every screen except the video player, while there is a
song in the queue (UX-15):
- Its × (shown only while paused) closes the music: the song and its queue go, the player stops,
  and a toast offers Undo.
- At launch a saved queue that last played more than 24 hours ago comes back hidden: it is in the
  Queue page, but the bar and the OS media controls leave it out until music plays or the queue
  changes. A queue saved before the time was kept counts as old.

### History (D-05)
- Every shell page visited (with the Music section it showed) is a history entry, 100 at most.
  Back and Forward in the toolbar, Alt+← / Alt+→ (also ⌘[ / ⌘] on macOS) and the mouse's side
  buttons move through it. A new page after Back drops what was ahead. An arrow with nowhere to
  go is drawn at 30% (`LumeOpacity.disabled`, UX-14), so it reads as unavailable in light mode too.
- Detail pages show a trail in the toolbar (Albums › Harmattan); the section in it opens that section.
- The video player is never an entry. Its Back returns to the page shown before it (Home if none).
- Each page's scroll offset is kept, so Back lands where the user left it.

### Command palette (D-06)
- Ctrl+K (⌘K), Ctrl+F, or the Search button at the toolbar's right. One box over grouped results.
- Empty box: Recent searches (last 6 chosen from), Pages (Recent, Songs, Albums, Artists, Playlists,
  Queue, Settings, with their shortcuts), Actions (Open file, Add music folder, Show or hide the
  sidebar, Theme: Dark / Light / Follow system).
- Typing (after 120 ms): matching Pages, Actions and Settings sections, then Videos (Recent), Folders
  (of recent videos, shown in the file manager), Songs (play), Albums, Artists and Playlists (open),
  5 each. Every word must appear; a match at the start ranks first. "Nothing matches “…”" when empty.
- Typing also finds (UX-13): Turn shuffle on/off, Repeat all songs / Repeat this song / Turn repeat
  off (the ones that change something), Sleep timer: 15–90 min / end of this video or song / Turn off
  sleep timer, and Open equalizer. Settings lists every setting row by its label (`settings_index.dart`)
  with "Settings · page" under it; a match on the page name or the row's hint counts, so "subtitle
  size" finds Size and "flicker" finds Hardware decoding. Choosing one opens its settings page.
- Keyboard: ↑ ↓ or Tab / Shift+Tab move, Enter chooses, Esc closes. Hover moves the selection too.
  A recent search fills the box instead of closing.

### Right panel (D-07)
- On windows 1200 wide and up, the mini bar's Lyrics and Queue buttons, Ctrl+L and Ctrl+Shift+Q open
  a panel beside the page instead of covering it: Lyrics and Queue tabs, a close button, resizable
  from its left edge. Pressing the button for the open tab closes it.
- Narrower windows keep the Now Playing overlay for lyrics and the Queue page (`/music/queue`). The
  panel hides while the window is too narrow and comes back when it widens.

## Home
- First run (nothing played): a left-aligned welcome, "Drop a video anywhere here, or open one.",
  with **Open file** (Ctrl+O) as the one filled button and **Add music folder** as an outlined one
  (UX-14). The heading uses `TightText`, which pulls a comma or full stop against its word, since
  the ExtraBold face leaves a visible gap there. No box: the whole page takes drops, and while files
  hover its edges glow and it says "Drop to play" (D-11).
- Recent (D-11): Continue watching first, the newest unfinished video large with up to four more
  beside it (under it on a narrow window). Then Earlier, a grid that adds columns as the window
  widens. Thumbnails are the frame at 10% of the length.
- Cards say state, not labels: "42 min left" on an unfinished video, nothing on a new one. A
  watched video has a quiet full bar instead of the word.
- Episodes of one show (names like Show.S01E02 or Show 1x02) stack into one card, "8 episodes,
  2 watched", which plays the newest episode not yet watched.
- Right-click a card → Remove from recent, Show in folder (a show's card: Remove from recent).

## Video player
Layers (bottom→top): video · scrims · top bar · control bar · panel · toasts.
- Mouse idle 2.5s while playing → hide chrome + cursor.
- Click video = play/pause; double-click = fullscreen; wheel = volume.
- Drag a subtitle file onto video = load it; drag a video = replace.
- Top bar (UX-03): back arrow over a soft dark shade; while paused, the video's clean name
  ("Kitchen Stories · S1 E1", "Arrival · 2016") rather than the file name.
- Control bar: ⏮ ⏭ beside Play when the folder (or the files opened together) has a video before
  or after this one; the missing side stays inert.
- Right-click (UX-03): Subtitles, Audio, Speed · Fullscreen, Mini-player, Always on top · Sync
  subtitles to audio, Screenshot, Show in folder.
- End screen (UX-03): at the end of a video opened alone, a dark layer over the last frame.
  With a next video in the folder: "Up next", its name, Next episode (or Next video), Replay and
  Back. An episode followed by an episode starts by itself after 8 s ("Starts in 8 s", Cancel).
  Without one: "Finished", the name, Replay and Back. Playing again or opening a file clears it.
- Can't play: names the file with Open another file (filled) and Back to Home (outlined) buttons.

### Panel pages
**Home**
```
[ SUBTITLES  English ] [ AUDIO  English 7.1 ]
[ SPEED      1x      ] [ ZOOM   Original    ]
☾ Sleep timer                     Off  ›
⫶ Equalizer                       Off  ›   (opens the equalizer dialog)
─────────────────────────────────────────
▭ Enable subtitles               [toggle]
⏲ Playback settings                    ›
Tт Subtitle style                       ›   (the Subtitle style page)
```
Tiles (UX-04): a track with no language reads `Track 1 · 1.0`, a subtitle file with no language in its name `From file`.
**Subtitles** (header action: Customize → Subtitle style)
- Off · Upload subtitle file ⤒ · Sync subtitle to audio › · Search online ›
- Search box, hint "Find a language" (filters the tracks and online languages below).
- Loaded/embedded tracks first (✓ on selected), then online languages with counts.
- No API key: the online line has **Add key**, which opens a page in the panel to paste one (same key as Settings > Accounts); saving searches again.
- Tap a language → list of results (release name, hash-match badge, downloads) → tap downloads + selects.
- Picking a track (or Off) is saved per file in `media_prefs.sub_track` (track id or `no`) and restored on reopen once mpv lists the tracks; V saves too. C and Enable subtitles only hide/show and keep the track.
- Upload subtitle file opens the file dialog (srt, ass, ssa, vtt, sub); dropping a subtitle file on the video does the same. The file is loaded with `sub-add … select`, listed in `external_subtitles` (source `upload`) and saved as the choice `file:<path>` (track ids of added files change between plays). On reopen each listed file that still exists is added again after mpv loads the video, the chosen one with `select`, the rest with `auto`.

**Sync to audio**
- Waveform icon, text "Subtitles out of sync? We'll line them up for you."
- Big offset `0.0s` + caption SUBTITLE OFFSET.
- Buttons: −1.0s · −0.1s · +0.1s · +1.0s (manual, the same units as the offset above them), then **Line heard now**: press as a line is spoken, and the line on screen (or, with none, the next line) starts at that moment (mpv `sub-start`, else `sub-step 1`; UX-12).
- Primary: **Start sync** (Quick) · link: Deep sync, with its hint under it: "Slower. Also handles ad breaks and cut scenes."
- States: idle → running (spinner, Cancel) → done (toast + new offset) / failed.
- Automatic part (P4-06): **Start sync** matches the lines to the speech in Lume (one shift plus a frame rate fix), **Deep sync** runs alass with splits (docs/05 — SyncService flow). While it runs the two buttons become a spinner, "Lining up subtitles…" (or "Deep sync running…") and **Cancel**; while Quick sync reads the sound the spinner is a ring that fills with the read progress instead, and it stays full while the lines are matched (a spinner over the video starves the sync on slow machines); the offset buttons stay usable. Done → the synced file is loaded and selected, the offset goes to 0 and the toast says "Subtitles shifted by −2.0s". Subtitles that fit nowhere → "These subtitles don't match the speech. They may be for another version of the video." Other failures → "Couldn't sync these subtitles." Both with **Try Deep sync** (after a Quick sync) and **Adjust manually** (keeps the page open for the offset buttons). Image subtitles, no subtitle selected and missing tools each get their own toast. Cancel leaves no toast.
- Manual part (P3-03): the steps set mpv `sub-delay` (positive shows subtitles later) and match Shift+Z, Z, X and Shift+X; header **Reset** puts it back to 0; the Subtitles page's Sync row shows the offset when it isn't 0. The figure follows mpv's observed `sub-delay`, so the page, the keys and a restored offset always agree. Each change is saved per file in `media_prefs.sub_delay_ms` and put back on reopen; any other file starts at 0.

**Audio** — list of tracks (label rules in 04), ✓ selected. Audio delay row ›.

**Playback**
- Speed segmented: 0.5 · 0.75 · 1 · 1.25 · 1.5 · 2, so the ] and [ steps either side of 1x land on one (UX-04); double-click the value → custom input 0.1–4 (0.25 and above 2 are typed or stepped to).
- Zoom segmented: Original · Fill · Stretch.
- Volume boost slider 100–600%.
- Modify colors ›

**Modify colors** (header: Reset all)
Brightness −100…100 · Contrast 0–200% · Saturation 0–200% · Hue −180…180°.

**Subtitle style** — size, color swatches, outline, background on/off + opacity,
position; live preview line on the video. Header: Reset. Last row: Override
ASS styles (off: styled ASS subtitles keep their own look). Every change shows
at once and is saved as the default for all videos (`subs.style`) half a
second after the last one. While the page is open and no subtitle is on
screen, the video shows "This is how subtitles will look".

**Sleep timer** — Off · 15 · 30 · 45 · 60 · 90 min · End of file. Active shows countdown on Home row.

## Music
- **First run:** "Add your music folder" CTA → folder picker → scan progress bar in
  header (`Scanning 1,240 / 5,800`) — library is usable while scanning.
- **Header:** the section's name, scan progress and the queue button. Add folder is on the first-run
  screen and in Settings > Library, not here (UX-06).
- **Songs:** Play and Shuffle for the whole list, then "N songs · X h Y min", then a virtualized table
  with a sticky header: # · Title · Artist · Album · Length. Click a heading to sort, again to flip it.
  Drag a column's left edge to resize Artist or Album. View options holds Date added order and
  comfortable or compact rows. Size and density are kept (D-09).
- **Albums:** "N albums" and a Sort menu (Name, Artist, Year, Recently added) over a grid of cards. A
  card shows artist · year; on hover or focus a round amber play button on the cover plays the album.
- **Artists:** grid of cards, names set left like album cards. An album or artist with no tags gets
  drawn art like the rest (a "?" for Unknown Artist); a long title on drawn art shrinks a little to
  fit rather than cut a word (UX-08).
- **Album page (D-10):** on a wide window the art column (cover, title, artist, year, song count,
  length, file format such as FLAC · 96 kHz, Play, Shuffle, and "…" with Play next, Add to queue,
  Add to playlist and Show in folder for the whole album) stays put on the left while the songs
  scroll on the right. The cover sits clear of the toolbar, and the cover's colour rises gently
  rather than starting with a line. A song by the album's own artist doesn't repeat the name; a
  guest artist still shows. Albums on more than one disc get a Disc N heading over each. Narrower,
  the art sits above the songs (UX-08).
- **Artist page (D-10):** header with Play and Shuffle, then their albums as one shelf oldest first
  with the year under each, then Most played (the top 5 played songs, one column) and All songs.
  On a wide window All songs runs in two columns. Under 800 px tall the header art is 144 px, so the
  shelf shows without scrolling (UX-08).
- **Playlists (UX-09):** a grid of cards like Albums, each with a mosaic of its first four
  different covers, a hover Play and its "…" menu; "New playlist" (filled) and "Import .m3u" above.
  New playlist opens the playlist straight away. The detail page says "Playlist" above the name,
  labels its columns, keeps drag reorder and import/export .m3u. An empty playlist shows a
  "Find songs to add" box: type, then Add a song in place; the box stays under the list after that.
- **Sidebar playlists (UX-09):** each playlist row shows its cover mosaic. Collapsed, the sidebar
  keeps a Playlists icon and a New playlist "+", and its tooltips open beside the icon, not over it.
- **Drag onto a playlist (UX-09b):** drag any song row (Songs, album, artist) onto a playlist in
  the sidebar, expanded or collapsed, to add it; the playlist gets an amber outline while the
  song is over it, and the usual toast (Undo, Open) follows. Dragging one of several picked songs
  takes them all; a plain click on a picked song still picks just that one, on release.
- **Dialogs (UX-09):** a darker scrim behind every dialog; the playlist name field has a visible
  border and a filled confirm button.
  Import reads UTF-8 (BOM or not), UTF-16 with a BOM, else Latin-1; takes
  `file://` entries; on Windows matches library paths in any letter case.
- **Context menu (track):** Play · Play next · Add to queue · Add to playlist › · Go to album · Go to artist · Show in folder.
- **Selecting songs (UX-01):** in every song list (Songs, album, artist, playlist) a double-click
  plays the list from that song and a single click picks the row. Ctrl (Cmd) adds or removes a row,
  Shift picks a run from the last clicked row, Ctrl+A picks the whole list and Esc drops the picks.
  With two or more picked, the song menu acts on all of them ("Play 3 songs", Play next, Add to
  queue, Add to playlist; on a playlist also Remove, or Delete) and leaves out the one-song items.
- **Search:** in the command palette (Ctrl+K, Ctrl+F or the toolbar's Search button, D-06); Music has no search box of its own.

### Now Playing
Left: large art (blurred art fills background at 30% opacity). Title, artist, album.
Seek, controls, shuffle/repeat, volume.
Right tabs: **Lyrics** (synced: current line `textPrimary` + scaled 1.05, others
`textSecondary`, auto-scroll, click = seek; plain: scrollable text; none: "No lyrics found" + Retry) · **Queue** (drag reorder, remove, clear, "Up next").

As built (P7-02): opens from the mini bar's art and song name and covers the whole
window, rail and bar included (`NowPlayingOverlay` in the shell, open state in
`nowPlayingProvider`). It rises in over `slow` (fades only with reduce motion); Esc
or the close button closes it, and it closes when the queue empties or a video
opens. The background is the cover decoded tiny and stretched at 30% opacity: a
blur filter or a full-window gradient drew a hard band under Linux software
rendering. Music keys keep working while it is open.

As built (P7-03): the tabs sit in a glass card on the right from 880 wide, and
under the song in narrower windows (`NowPlayingPanel`; the tab is kept in
`nowPlayingTabProvider`). Lyrics come from `songLyricsProvider` (LyricsService,
looked up when the tab shows the song). Synced: the current line sits 35% down
the list and the list follows it, waiting 4 s after the user scrolls; a click
seeks; a line without words shows ♪. Plain lyrics scroll as text. A small credit
says where the lyrics came from. "No lyrics found" says where Lume looked (or that
LRCLIB couldn't be reached) and Retry asks every source again. Instrumental songs
say so. The Queue tab is the queue page's list (`QueueList`) with Clear in the
tab bar. Every Clear keeps the playing song and shows "Queue cleared" with Undo,
which puts the songs back around that song (UX-05). Ctrl+L and the mini bar's lyrics button open Now Playing on Lyrics, and
close it when Lyrics already shows.

As built (D-16): the cover's colours fill the background (the D-14 wash with a
faint grain over it so the soft fall shows no steps). The song sits on the left
third (30% of the width, 260 to 420): cover, title (`displayS`), "artist · album",
seek, controls spread edge to edge, and volume across the full width, all on the
cover's left and right edges. The top row, 64 high, has close and "Now playing"
on the left and the tabs over the stage on the right. The stage has no card:
synced lyrics are `LumeType.lyric` (30/38), the sung line 800 weight, starting
level with the tab names, and fading out under the tabs as they scroll up. The
right panel keeps the smaller lines. Under 880 wide the stage sits under the
song; from 600 wide the cover (200) sits beside the song, below that above it.
Opening moves the cover up from the mini bar to its place while the view fades
in, and closing moves it back down (`CoverSpot`, `CoverFlight`); with reduce
motion it only fades.

As built (UX-07): sung lines are `textTertiary`, lines to come `textSecondary`,
and the lyrics scrollbar shows only under the pointer. When no lyrics come back
offline it says "Couldn't reach the lyrics service" and offers Retry and **Add
lyrics file**, which picks an `.lrc` or `.txt` and keeps it as the song's lyrics
(`LyricsService.importFile`; the song's folder is left alone). A "…" beside the
title adds the song to a playlist (with Undo and Open playlist on the toast),
goes to its album or artist (closing Now Playing first) or shows its file. On a
tall or short window the song column scrolls instead of clipping, and the stage
stops at 760 wide (`LumeNowPlaying.stageMax`), lined up with the tabs. The queue
(page and tab) calls the current song "Playing", gives "Up next" a count and the
time left, shows each song's cover, and has **Save as playlist**, which keeps
the playing song and everything up next.

### Equalizer dialog
Opened with Ctrl+E (music keys), the mini bar's equalizer button, or the video
panel's Equalizer row.
Lume panel with the title and on/off switch on top · preset menu (`LumeSelect`)
· preamp · 10 vertical sliders ±12dB · Reset and Done (UX-10).
Changes show at once and apply/save 150ms after the last one; a failed save shows
a toast, so there is no Cancel. While the equalizer is off the controls dim;
moving a slider or picking a preset turns it on. Moving a slider shows "Custom"
in the preset field. Reset goes back to Flat and leaves the on/off switch alone. On Windows the preamp is applied through
the volume (docs/04).

## Settings
| Section | Items |
|---------|-------|
| Playback | Hardware decoding (Fast/Compatible/Off), seek step, resume (ask/always/never), default speed, open-with help |
| Subtitles | Show on open, sidecar files, preferred languages; **Look**: preview, size, outline, position, colour, background and its opacity, override ASS styles, Reset look |
| Audio & music | Output device, preferred audio languages, Open equalizer; **Music**: ReplayGain (off/track/album), gapless |
| Library | Songs and albums count, last scan, music folders (add/remove/rescan), video folders |
| Accounts | OpenSubtitles sign-in, own API key, remaining downloads |
| Appearance & about | Theme (System/Dark/Light); **About**: version, source code, Check for updates, Keyboard shortcuts, licenses, log folder, Reset all settings |

**Two panes (D-08):** the section list on the left, the open section on the right,
left-aligned and 680 wide at most. Each section has its own address, `/settings/<name>`
(`/settings` opens Playback), so the command palette and Back/Forward reach it; the toolbar
trail reads Settings › section. Rows are plain, with a hairline under each and no cards. Wide
controls (segments) sit beside the setting's name when there is room. A part of a page (Music,
Look, About) has a smaller heading under the page title.

**As built (UX-11):** nine thin sections became six. General's one line (open with Lume)
moved to the foot of Playback, Music became a part of Audio & music, About a part of
Appearance & about; the old addresses `/settings/general`, `/settings/music` and
`/settings/about` open the section that holds them now.
- **Subtitles → Look:** the player's Subtitle style controls on the page, over a dark
  preview drawn by the player's own subtitle overlay ("This is how subtitles will look").
  They change the same style the player uses, so a video playing follows at once, and are
  saved half a second after the last change.
- **Output device** (`audio.device`, mpv `audio-device`): System default, then each output
  mpv lists (`audio-device-list`, read when the page opens). A saved output that isn't
  connected stays in the list as "<name> (not connected)". A pick moves what plays at once.
- **Library:** "1,240 songs in 98 albums" and "Last scanned Today, 02:14" (or "Not scanned
  yet") above the folders.
- **Check for updates** opens the releases page on GitHub. **Keyboard shortcuts → Show**
  opens a list of the main shortcuts from docs/08 in three groups (Anywhere, Video player,
  Music), keys on the left.
- **Reset all settings** is the last row, saying what stays (library, playlists, the
  OpenSubtitles sign-in), with a Reset button that asks first.

**As built (P8-02, before UX-11):** every section is on one page in that order, then **Reset to
defaults** (asked first; clears every docs/03 key but the OpenSubtitles account and the
per-speaker audio delays, then mpv and the equalizer follow). General has only the
open-with help for now: start page, remember window size and single instance have no
setting key yet, and Theme comes in P8-07. Playback: hardware decoding, seek step
(5/10/15/30 s), resume (ask/always/never), default speed (applied when a video opens).
Subtitles: show subtitles when a video opens (`subs.enabled`), load subtitle files next
to the video (`sub-auto`), preferred languages (chips in order with Add language; mpv
gets each code with its three-letter forms, `en` → `en,eng`), and Reset look (the look
itself is edited in the player's panel). Audio: preferred audio languages and Open
equalizer. Library: folders (missing ones marked "Folder not found"), Add folder,
Remove (asked first), Rescan with progress. About: version, Source code (GitHub),
Licenses (`showLicensePage` with the sections of `THIRD_PARTY_NOTICES.md` and Inter's
OFL added through `LicenseRegistry`), Open log folder. Volume and volume boost stay in
the player.

### Accounts (P4-04)
Only this section exists until P8-02. One OpenSubtitles card (UX-11: no card any more, plain
rows like the other pages; with no API key at all, "Online subtitles need an API key. Add one
below to search and download." comes first, then the key with **Save key** as the one filled
button, then the sign-in with an outlined **Sign in**; once there is a key, Sign in is the
filled button and the key waits under Advanced):
- **Signed out:** "Sign in to download more subtitles: 20 a day with a free account,
  5 without one.", Username and Password fields (eye button shows the password),
  **Sign in**. Errors under the fields: empty field, wrong username or password,
  no API key ("Add an API key above before you sign in."), offline, busy,
  no keychain. When the server refused the stored sign-in: "Your sign-in expired…",
  username filled in.
- **Signed in:** "Signed in as <name>", level, VIP badge, "18 of 20 downloads left
  today" with a bar (from `/infos/user`, read each time Settings opens; offline →
  Retry), **Sign out**.
- **Advanced** (opens by itself when there is no key at all): "Use my own API key",
  status (built-in key / "Using your own key ending in 1a2b." / no key, in warning
  color), hidden key field with **Save key**, **Remove my key** when one is saved.
  The key goes to the keychain, never to SQLite or logs.

## Mini-player
- 400×225 default, always-on-top, frameless, remembers position/size.
- Hover: play/pause, seek bar, restore (↗), close.
- Esc or restore → back to full window at the same position.

As built (P8-01): P, the control bar button or the right-click menu turn it on. A
new one opens at 400×225 in the bottom-right corner of the screen the window is on
(UX-03; of the full window when the screen can't be read); after that it opens where the last one was (`ui.miniPlayerBounds`,
saved when it is moved, resized or closed; a saved place on no screen any more goes back to the corner). The video fills it: click plays or
pauses, drag moves the window, double-click goes back. Its edges resize it, down to
240×135. Close (×) stops the video and shows Home in the full window, like Back.
From fullscreen it leaves fullscreen and goes back to fullscreen on restore.

## Key flows

### Open & resume
Open file → hash (isolate) → known? → position in range? → toast "Resume from 1:02:13?" [Resume] [Start over] (auto-dismiss = resume per setting) → apply saved sub/audio track + sub delay.

### Opening music files
Music files opened by drop, "Open with Lume", the command line or a second launch replace the queue
and play in the mini bar (a video among them wins; `.mp4` counts as video). A song in the music
library plays as its library row. A song from outside the library plays from its own tags (read in
an isolate, titled by its file name when they can't be read) but isn't added to the library: it
gets no play count, can't go in a playlist, has no Go to album / Go to artist, and is left out of
the queue saved for the next launch.

### Find online subtitles
Panel → Subtitles → languages load (spinner) → pick English (125) → pick result → downloading → loaded + selected → toast "Loaded · 18 downloads left today".
The search box at the top of the Subtitles page filters tracks and languages. Under the
"Online" caption ("Online, matched by name" when the file's hash found nothing): a
spinner while searching, "No subtitles found online", "You're offline" with Retry, or
"Online search needs an OpenSubtitles API key". Results show the release name, an
"Exact match" badge for hash matches, SDH and the download count. A full download
limit shows "Download limit reached. Resets at <time>. Sign in for more." and stays on
the results. Search online › opens a title box (filled from the file name) that lists
languages the same way. No flags for now.

### Fix out-of-sync subtitles
Panel → Subtitles → Sync to audio → Start sync → running → "Shifted by +1.2s" → still off? nudge ±0.1 → offset saved for this file.

### First music launch
Music tab → empty state → Add folder → scan → albums appear progressively → play → mini bar + OS media controls active.

## Copy and states (D-17)
- Empty pages say what is missing in one line under a plain heading, with text buttons
  (New playlist, Import .m3u) on the left edge. No icon above them.
- Recent cards show where a video stopped ("Stopped at 12:04"), not a Resume label.
- A file that can't be played shows its name and the reason on the dark player, with
  Open another file and Back to Home.
