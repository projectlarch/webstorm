#!/bin/sh
# Build the WebStorm AppImage from JetBrains' official Linux tarball.
#
#   ./build.sh                            latest stable release, this machine's architecture
#   WEBSTORM_VERSION=2026.3.2 ./build.sh  a specific version
#
# Output: dist/WebStorm-<version>-<arch>.AppImage and its .zsync file.
# Needs:  curl tar gzip sha256sum python3 rsvg-convert file, ~7 GB of disk.
#
# Nothing else is bundled: WebStorm ships its own Java runtime, and the libraries that
# uses (X11/Wayland, fontconfig, freetype, ALSA, NSS, ...) are part of Larch OS.
set -eu

cd "$(dirname "$0")"
ROOT=$(pwd)

ARCH=${ARCH:-$(uname -m)}
REPO=${GITHUB_REPOSITORY:-projectlarch/webstorm}
WORK=${WORK:-$ROOT/build}
DIST=$ROOT/dist
APPDIR=$WORK/AppDir
VERSION=${WEBSTORM_VERSION:-$(sh "$ROOT/latest-version.sh")}
VERSION=${VERSION#v}

case $ARCH in
  x86_64)  TARBALL=WebStorm-$VERSION.tar.gz ;;
  aarch64) TARBALL=WebStorm-$VERSION-aarch64.tar.gz ;;
  *) echo "unsupported architecture: $ARCH" >&2; exit 1 ;;
esac
for tool in curl tar gzip sha256sum python3 rsvg-convert file; do
  command -v $tool >/dev/null || { echo "$tool is required" >&2; exit 1; }
done

echo "Building WebStorm $VERSION for $ARCH"

# ---- download ---------------------------------------------------------------
URL=https://download.jetbrains.com/webstorm/$TARBALL
mkdir -p "$WORK/dl" "$DIST"
cd "$WORK/dl"
if [ ! -f "$TARBALL" ]; then
  curl -fL --no-progress-meter --retry 3 "$URL" -o "$TARBALL.part"
  mv "$TARBALL.part" "$TARBALL"
fi
curl -fsSL --retry 3 "$URL.sha256" -o "$TARBALL.sha256"
sha256sum -c "$TARBALL.sha256"

# ---- AppDir -----------------------------------------------------------------
rm -rf "$APPDIR"
IDE=$APPDIR/opt/webstorm
mkdir -p "$IDE"
tar -xzf "$TARBALL" -C "$IDE" --strip-components=1 --no-same-owner

# The tarball must be the version and architecture asked for
python3 - "$IDE/product-info.json" "$VERSION" "$ARCH" <<'PY'
import json, sys
path, version, arch = sys.argv[1:]
info = json.load(open(path))
want = {"x86_64": "amd64", "aarch64": "aarch64"}[arch]
got = (info["version"], info["launch"][0]["arch"])
if got != (version, want):
    sys.exit(f"tarball contains {got}, expected {(version, want)}")
PY

# The AppImage is read-only, so WebStorm can't patch itself: turn off its own updater
# (plugin updates still work). New versions come as new releases of this repository.
printf '\n# Added by the AppImage build: updates come from the AppImage\nide.no.platform.update=true\n' \
  >> "$IDE/bin/idea.properties"

install -m 755 "$ROOT/appdir/AppRun" "$APPDIR/AppRun"
cp "$ROOT/appdir/webstorm.desktop" "$APPDIR/"
cp "$IDE/bin/webstorm.svg" "$APPDIR/webstorm.svg"
# appimagetool makes .DirIcon (the icon file managers and app stores show) from a PNG only
rsvg-convert -w 256 -h 256 "$IDE/bin/webstorm.svg" -o "$APPDIR/webstorm.png"

# Quick check that the launcher and its Java runtime work before packing
"$APPDIR/AppRun" --version

# ---- pack -------------------------------------------------------------------
TOOL=$WORK/appimagetool-$(uname -m).AppImage
if [ ! -x "$TOOL" ]; then
  curl -fL --no-progress-meter --retry 3 \
    "https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-$(uname -m).AppImage" \
    -o "$TOOL"
  chmod +x "$TOOL"
fi

OUT=WebStorm-$VERSION-$ARCH.AppImage
cd "$DIST"
rm -f "$OUT" "$OUT.zsync"
# --appimage-extract-and-run: works without FUSE (containers, CI).
# appimagetool writes its output into $OWD; set it so a stale inherited value can't
# redirect the output (see ../node/build.sh).
OWD=$DIST ARCH=$ARCH "$TOOL" --appimage-extract-and-run --no-appstream \
  -u "gh-releases-zsync|${REPO%/*}|${REPO#*/}|latest|WebStorm-*-$ARCH.AppImage.zsync" \
  "$APPDIR" "$OUT"

# GitHub refuses release files of 2 GiB or more
size=$(stat -c %s "$OUT")
[ "$size" -lt 2147483648 ] || { echo "$OUT is too big for a GitHub release: $size bytes" >&2; exit 1; }

ls -la "$DIST"
