#!/usr/bin/env bash
# Build an RPM from Anthropic's official claude-desktop .deb.
#
# Usage: build-rpm.sh [version|latest]
# Prints the path of the RPM in dist/ on stdout; progress goes to stderr.
# A version that is already built is not built again.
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

EXISTING="$(compgen -G "$DIST_DIR/claude-desktop-$VERSION-1.*.rpm" | head -n 1 || true)"
if [[ -n "$EXISTING" ]]; then
  step "Building RPM"
  ok "Already built: $(basename "$EXISTING")"
  echo "$EXISTING"
  exit 0
fi

rm -rf "$TOPDIR"
mkdir -p "$TOPDIR/SOURCES" "$DIST_DIR"

step "Building RPM"
DATA_MEMBER="$(ar t "$DEB" | grep '^data\.tar\.' | head -n 1)"
[[ -n "$DATA_MEMBER" ]] || die "no data.tar.* member in $DEB"
PKG_DATA="claude-desktop-$VERSION-data.${DATA_MEMBER#data.}"
extract_payload() {
  (cd "$TOPDIR/SOURCES" && ar x "$DEB" "$DATA_MEMBER" && mv "$DATA_MEMBER" "$PKG_DATA")
}
run_step "Extracting payload" "$WORK/extract.log" extract_payload

# The RPM is only ever installed on the machine that built it, so favour build
# speed over the very high zstd level Fedora uses for distributed packages.
run_step "Packaging with rpmbuild" "$WORK/rpmbuild.log" \
  rpmbuild -bb "$ROOT/packaging/claude-desktop.spec" \
  --define "_topdir $TOPDIR" \
  --define "_binary_payload w7.zstdio" \
  --define "pkg_version $VERSION" \
  --define "pkg_data $PKG_DATA"

RPM="$(find "$TOPDIR/RPMS" -name '*.rpm' | head -n 1)"
[[ -n "$RPM" ]] || die "rpmbuild produced no RPM"
cp "$RPM" "$DIST_DIR/"
ok "Built $(basename "$RPM") ($(human_size "$RPM"))"
echo "$DIST_DIR/$(basename "$RPM")"
