#!/usr/bin/env bash
# Build an RPM from Anthropic's official claude-desktop .deb.
#
# Usage: build-rpm.sh [version|latest]
# Output: dist/claude-desktop-<version>-1.<dist>.<arch>.rpm
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/scripts/lib/common.sh"

WANT_VERSION="${1:-latest}"
WORK="$ROOT/build"
TOPDIR="$WORK/rpmbuild"
DIST_DIR="$ROOT/dist"

need_cmd rpmbuild rpm-build
need_cmd ar binutils
need_cmd tar

DEB="$("$ROOT/scripts/fetch-deb.sh" "$WANT_VERSION" "$WORK/download")"
VERSION="$(basename "$DEB" | cut -d_ -f2)"

rm -rf "$TOPDIR"
mkdir -p "$TOPDIR/SOURCES" "$DIST_DIR"

log "Extracting payload from $(basename "$DEB")"
DATA_MEMBER="$(ar t "$DEB" | grep '^data\.tar\.' | head -n 1)"
[[ -n "$DATA_MEMBER" ]] || die "no data.tar.* member in $DEB"
PKG_DATA="claude-desktop-$VERSION-data.${DATA_MEMBER#data.}"
(cd "$TOPDIR/SOURCES" && ar x "$DEB" "$DATA_MEMBER" && mv "$DATA_MEMBER" "$PKG_DATA")

log "Building RPM"
rpmbuild -bb "$ROOT/packaging/claude-desktop.spec" \
  --define "_topdir $TOPDIR" \
  --define "pkg_version $VERSION" \
  --define "pkg_data $PKG_DATA"

find "$TOPDIR/RPMS" -name '*.rpm' -exec cp -v {} "$DIST_DIR/" \;
