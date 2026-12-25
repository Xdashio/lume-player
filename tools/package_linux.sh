#!/usr/bin/env bash
# Packages the Linux release build as an AppImage and a .deb (P9-02, docs/09).
#
# First build and fetch the bundled tools:
#
#     flutter build linux --release
#     dart run tools/fetch_tools.dart
#     tools/package_linux.sh            # both, into dist/
#     tools/package_linux.sh deb        # or one of them
#
# Both carry the build machine's libmpv and the libraries it needs. Lume links
# to that libmpv by its soname (libmpv.so.1 on Ubuntu 22.04), which newer
# systems no longer have. See linux/packaging/appimage-excludelist for what is
# left to the system. The .deb installs to /opt/lume. Packing the AppImage
# needs appimagetool, which this script downloads (pinned, checksummed) unless
# APPIMAGETOOL names one.
#
# x86_64 only for now. Needs: dpkg-deb, ldd, patchelf, curl, sha256sum,
# desktop-file-validate (appimagetool stops without it).
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_ID="io.github.xdashio.lume"
BUNDLE="$ROOT/build/linux/x64/release/bundle"
PACKAGING="$ROOT/linux/packaging"
OUT="${OUT:-$ROOT/dist}"
WORK="$ROOT/build/package-linux"
VERSION="${VERSION:-$(sed -n 's/^version: *\([0-9.]*\).*/\1/p' "$ROOT/pubspec.yaml")}"
MAINTAINER="${MAINTAINER:-Lume contributors}"

APPIMAGETOOL_VERSION="1.9.0"
APPIMAGETOOL_URL="https://github.com/AppImage/appimagetool/releases/download/$APPIMAGETOOL_VERSION/appimagetool-x86_64.AppImage"
APPIMAGETOOL_SHA256="46fdd785094c7f6e545b61afcfb0f3d98d8eab243f644b4b17698c01d06083d1"

ICON_SIZES=(16 24 32 48 64 128 256 512)

die() { echo "package_linux: $*" >&2; exit 1; }

check_bundle() {
  [[ -x "$BUNDLE/lume" ]] || die "no release build at $BUNDLE; run flutter build linux --release"
  if [[ ! -d "$BUNDLE/tools" ]]; then
    echo "package_linux: warning: no tools/ in the bundle; subtitle sync will" \
      "look on PATH. Run dart run tools/fetch_tools.dart first." >&2
  fi
  [[ -n "$VERSION" ]] || die "no version in pubspec.yaml"
}

# Desktop entry, icons and AppStream data under <root>/usr/share.
install_shared() {
  local root="$1"
  install -Dm644 "$PACKAGING/$APP_ID.desktop" \
    "$root/usr/share/applications/$APP_ID.desktop"
  install -Dm644 "$PACKAGING/$APP_ID.metainfo.xml" \
    "$root/usr/share/metainfo/$APP_ID.metainfo.xml"
  for size in "${ICON_SIZES[@]}"; do
    install -Dm644 "$ROOT/assets/branding/icons/lume-$size.png" \
      "$root/usr/share/icons/hicolor/${size}x${size}/apps/$APP_ID.png"
  done
  install -Dm644 "$ROOT/assets/branding/lume-mark.svg" \
    "$root/usr/share/icons/hicolor/scalable/apps/$APP_ID.svg"
}

build_deb() {
  local root="$WORK/deb"
  rm -rf "$root"
  mkdir -p "$root/opt/lume" "$root/usr/bin" "$root/DEBIAN"
  cp -a "$BUNDLE/." "$root/opt/lume/"
  bundle_libmpv "$root/opt/lume/lib"
  write_launcher "$root/usr/bin/lume" /opt/lume
  install_shared "$root"
  install -Dm644 "$ROOT/THIRD_PARTY_NOTICES.md" \
    "$root/usr/share/doc/lume/THIRD_PARTY_NOTICES.md"

  local size
  size="$(du -sk --exclude=DEBIAN "$root" | cut -f1)"
  cat >"$root/DEBIAN/control" <<EOF
Package: lume
Version: $VERSION
Section: video
Priority: optional
Architecture: amd64
Maintainer: $MAINTAINER
Installed-Size: $size
Depends: libgtk-3-0t64 | libgtk-3-0, libsecret-1-0, libasound2t64 | libasound2, libegl1, libgl1, libgles2, libvulkan1, libxcb-shape0
Recommends: mesa-va-drivers
Homepage: https://github.com/Xdashio/lume-player
Description: Lume Video Player
 Plays the video and music files on your computer: subtitles that stay in
 sync, resume where you stopped, and a music library with lyrics.
EOF
  # Refresh the menu and icon caches where the tools exist.
  cat >"$root/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t /usr/share/icons/hicolor || true
fi
EOF
  cp "$root/DEBIAN/postinst" "$root/DEBIAN/postrm"
  chmod 755 "$root/DEBIAN/postinst" "$root/DEBIAN/postrm"

  mkdir -p "$OUT"
  dpkg-deb --root-owner-group --build "$root" \
    "$OUT/lume_${VERSION}_amd64.deb" >/dev/null
  echo "$OUT/lume_${VERSION}_amd64.deb"
}

# Whether a library name is on the exclude list.
excluded() {
  local name="$1" prefix
  while read -r prefix; do
    [[ -z "$prefix" || "$prefix" == \#* ]] && continue
    [[ "$name" == "$prefix"* ]] && return 0
  done <"$PACKAGING/appimage-excludelist"
  return 1
}

# libmpv as the build machine has it: whichever soname media_kit would load.
find_libmpv() {
  local name path
  for name in libmpv.so.2 libmpv.so.1; do
    path="$(ldconfig -p | awk -v n="$name" '$1 == n { print $NF; exit }')"
    [[ -n "$path" ]] && { echo "$path"; return; }
  done
  die "libmpv not found; install libmpv-dev (or libmpv2) on the build machine"
}

# Copies libmpv and every library it needs, minus the exclude list, to <libdir>.
# Each copy looks for its own libraries beside itself ($ORIGIN). That is used
# instead of LD_LIBRARY_PATH because Lume's child processes (xdg-open for "Show
# in folder") would inherit the variable and load these copies too.
bundle_libmpv() {
  local libdir="$1" libmpv name path copied=0 skipped=0
  command -v patchelf >/dev/null || die "patchelf not found; install patchelf"
  libmpv="$(find_libmpv)"
  cp -L "$libmpv" "$libdir/$(basename "$libmpv")"
  patchelf --set-rpath '$ORIGIN' "$libdir/$(basename "$libmpv")" \
    "$libdir/libmedia_kit_video_plugin.so"
  # ldd lists every library libmpv needs, directly or not.
  while read -r name path; do
    [[ -z "$path" || ! -f "$path" ]] && continue
    if excluded "$name"; then
      skipped=$((skipped + 1))
      continue
    fi
    [[ -e "$libdir/$name" ]] && continue
    cp -L "$path" "$libdir/$name"
    patchelf --set-rpath '$ORIGIN' "$libdir/$name"
    copied=$((copied + 1))
  done < <(ldd "$libmpv" | awk '$2 == "=>" && $3 ~ /^\// { print $1, $3 }')
  echo "package_linux: bundled $(basename "$libmpv") and $copied libraries" \
    "($skipped left to the system)" >&2
}

# Writes the script that starts Lume in <dir>. It names the bundled libmpv
# because media_kit would otherwise open the system's copy where there is one.
# <dir> may use $HERE, the folder the script is in.
write_launcher() {
  local file="$1" dir="$2" libmpv
  libmpv="$(basename "$(find_libmpv)")"
  cat >"$file" <<EOF
#!/bin/sh
# Starts Lume with its own libmpv.
HERE="\$(dirname "\$(readlink -f "\$0")")"
export LIBMPV_LIBRARY_PATH="$dir/lib/$libmpv"
exec "$dir/lume" "\$@"
EOF
  chmod 755 "$file"
}

# Builds the AppDir only; build_appimage packs it.
build_appdir() {
  local appdir="$WORK/Lume.AppDir"
  rm -rf "$appdir"
  mkdir -p "$appdir/usr/lib/lume"
  cp -a "$BUNDLE/." "$appdir/usr/lib/lume/"
  install_shared "$appdir"

  bundle_libmpv "$appdir/usr/lib/lume/lib"
  write_launcher "$appdir/AppRun" '$HERE/usr/lib/lume'
  # appimagetool wants the desktop entry and icon at the top.
  cp "$PACKAGING/$APP_ID.desktop" "$appdir/$APP_ID.desktop"
  cp "$ROOT/assets/branding/icons/lume-256.png" "$appdir/$APP_ID.png"
  ln -sf "$APP_ID.png" "$appdir/.DirIcon"
  echo "$appdir"
}

appimagetool_path() {
  if [[ -n "${APPIMAGETOOL:-}" ]]; then
    echo "$APPIMAGETOOL"
    return
  fi
  local tool="$ROOT/build/tools-cache/appimagetool-$APPIMAGETOOL_VERSION-x86_64.AppImage"
  if [[ ! -f "$tool" ]]; then
    mkdir -p "$(dirname "$tool")"
    curl -fsSL -o "$tool.part" "$APPIMAGETOOL_URL"
    echo "$APPIMAGETOOL_SHA256  $tool.part" | sha256sum -c --quiet - ||
      die "appimagetool checksum mismatch"
    mv "$tool.part" "$tool"
    chmod 755 "$tool"
  fi
  echo "$tool"
}

build_appimage() {
  local appdir tool
  appdir="$(build_appdir)"
  tool="$(appimagetool_path)"
  mkdir -p "$OUT"
  # No FUSE on CI runners: let appimagetool unpack itself instead.
  APPIMAGE_EXTRACT_AND_RUN=1 ARCH=x86_64 "$tool" --no-appstream \
    "$appdir" "$OUT/Lume-$VERSION-x86_64.AppImage" >&2
  echo "$OUT/Lume-$VERSION-x86_64.AppImage"
}

main() {
  check_bundle
  case "${1:-all}" in
    deb) build_deb ;;
    appdir) build_appdir ;;
    appimage) build_appimage ;;
    all)
      build_deb
      build_appimage
      ;;
    *) die "usage: $0 [all|deb|appimage|appdir]" ;;
  esac
}

main "$@"
