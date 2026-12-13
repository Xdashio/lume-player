# Lume prompt pack

One prompt = one task = one branch = one PR. Run them in order.

## How to use
1. Start a fresh agent session (opencode or Claude Code) in the repo root.
2. Paste **one** prompt. Let it finish. Review the diff, run the app, merge.
3. Next prompt. Don't batch prompts — small steps, like a real team.

Every prompt assumes the agent follows `AGENTS.md` (rules + definition of done).
If an agent says the docs are wrong or unclear, fix the docs first, then rerun.

## Standard ending (already implied by AGENTS.md — paste it if your agent drifts)
```
Before finishing: dart format, flutter analyze clean, flutter test green, run on Linux
--release. Commit with a conventional commit on the named branch. Summarize what you
did, what you could not verify (Windows/macOS), and any doc you changed. Do not start
the next task.
```

## Files
| Phase | File | Goal |
|-------|------|------|
| 0 | phase-0-foundations.md | scaffold, theme, CI, engine spike, DB |
| 1 | phase-1-video-core.md | play, seek, resume |
| 2 | phase-2-panel.md | floating settings panel |
| 3 | phase-3-subtitles.md | local subtitles |
| 4 | phase-4-online-subs-sync.md | OpenSubtitles + alass sync |
| 5 | phase-5-music-library.md | scan + browse |
| 6 | phase-6-music-playback.md | queue, gapless, EQ, media keys |
| 7 | phase-7-lyrics-now-playing.md | lyrics + Now Playing |
| 8 | phase-8-polish.md | mini-player, settings, a11y, perf, system theme, controls, layout, artwork |
| 9 | phase-9-release.md | installers + v1.0.0 |
| macOS | macos-pack.md | first Mac contributor: setup, build, macOS checks (read docs/13 first) |
