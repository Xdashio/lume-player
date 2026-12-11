# Phase 9 — Release

## P9-01 — Icon & metadata
```
Task P9-01, branch p9/01-icon.
Read docs/06 (App icon).
- Create the icon (SVG source in assets/branding), export PNG sizes, .ico, .icns; wire into
  linux .desktop, windows runner, macos AppIcon. App name/version/bundle ids set everywhere.
```

## P9-02 — Linux packages
```
Task P9-02, branch p9/02-linux-pkg.
Read docs/09 (Packaging, File associations).
- AppImage that bundles libmpv + deps + tools/; .deb depending on libmpv2.
- .desktop with MimeType list. Script in tools/package_linux.sh.
Done when: AppImage runs on a clean Ubuntu 22.04 VM/container without libmpv installed.
```

## P9-03 — Windows installer
```
Task P9-03, branch p9/03-windows-pkg.
- Inno Setup script: install, Start menu, uninstall, opt-in file associations, tools/ bundled.
- Portable zip. Script in tools/package_windows.iss.
```

## P9-04 — macOS dmg
```
Task P9-04, branch p9/04-macos-pkg.
- Universal build, CFBundleDocumentTypes, tools/ inside the bundle (ad-hoc signed),
  create-dmg. README section on opening an unsigned app.
```

## P9-05 — Release workflow
```
Task P9-05, branch p9/05-release-ci.
Read docs/09 (release.yml).
- On tag v*: build 3 OSes, fetch tools, package, SHA256SUMS, draft GitHub Release.
- OS_API_KEY from secrets via --dart-define. THIRD_PARTY_NOTICES.md complete.
```

## P9-06 — README & launch
```
Task P9-06, branch p9/06-launch.
- README: screenshots/GIF, features, install per OS, build from source, FAQ (unsigned
  warnings, OpenSubtitles limits). Update docs/01 if v1 scope shifted.
- Run docs/10 manual checklist on all 3 OSes; record results in the PR; tag v1.0.0.
```
