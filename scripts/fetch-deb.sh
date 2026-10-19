#!/usr/bin/env bash
# Download Anthropic's official claude-desktop .deb and verify it end to end:
#   pinned key fingerprint -> InRelease signature -> Packages SHA256 -> .deb SHA256
#
# Usage: fetch-deb.sh <version|latest> <output-dir>
# Prints the path of the verified .deb on stdout; progress goes to stderr.
set -euo pipefail

source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

WANT_VERSION="${1:-latest}"
OUT_DIR="${2:?usage: fetch-deb.sh <version|latest> <output-dir>}"

need_cmd curl
need_cmd gpg gnupg2
need_cmd awk gawk

ARCH="$(deb_arch)"
mkdir -p "$OUT_DIR"
WORK="$(mktemp -d "$OUT_DIR/.fetch.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

fetch() { curl -fsSL --retry 3 -o "$2" "$1" || die "download failed: $1"; }

# Hash listed for <path> in the SHA256 section of a Debian Release file.
release_sha256() {
  awk -v path="$2" '
    /^[^ ]/ { in_sha256 = ($1 == "SHA256:") ; next }
    in_sha256 && $3 == path { print $1; exit }
  ' "$1"
}

# "<version> <filename> <sha256>" for every stanza of a Packages index.
list_packages() {
  awk '
    BEGIN { RS = ""; FS = "\n" }
    {
      v = f = s = ""
      for (i = 1; i <= NF; i++) {
        if ($i ~ /^Version: /)  v = substr($i, 10)
        if ($i ~ /^Filename: /) f = substr($i, 11)
        if ($i ~ /^SHA256: /)   s = substr($i, 9)
      }
      if (v != "" && f != "" && s != "") print v, f, s
    }
  ' "$1"
}

verify_signing_key() {
  local fpr
  fpr="$(gpg --batch --show-keys --with-colons "$WORK/key.asc" 2>/dev/null | awk -F: '$1 == "fpr" { print $10; exit }')"
  [[ "$fpr" == "$SIGNING_KEY_FPR" ]] || die "signing key fingerprint mismatch: got '$fpr', want '$SIGNING_KEY_FPR'"
}

verify_release_signature() {
  local signer
  signer="$(gpg --batch --status-fd 1 --verify "$WORK/InRelease" 2>/dev/null | awk '$2 == "VALIDSIG" { print $NF }')"
  [[ "$signer" == "$SIGNING_KEY_FPR" ]] || die "InRelease is not signed by the pinned Anthropic key"
}

export GNUPGHOME="$WORK/gnupg"
mkdir -m 700 "$GNUPGHOME"

log "Verifying signing key and apt Release signature"
fetch "$SIGNING_KEY_URL" "$WORK/key.asc"
verify_signing_key
gpg --batch --quiet --import "$WORK/key.asc" 2>/dev/null
fetch "$APT_URL/dists/stable/InRelease" "$WORK/InRelease"
verify_release_signature

log "Fetching package index for $ARCH"
PACKAGES_PATH="main/binary-$ARCH/Packages"
fetch "$APT_URL/dists/stable/$PACKAGES_PATH" "$WORK/Packages"
[[ "$(sha256_of "$WORK/Packages")" == "$(release_sha256 "$WORK/InRelease" "$PACKAGES_PATH")" ]] \
  || die "Packages index does not match the signed InRelease"

if [[ "$WANT_VERSION" == latest ]]; then
  ENTRY="$(list_packages "$WORK/Packages" | sort -V | tail -n 1)"
else
  ENTRY="$(list_packages "$WORK/Packages" | awk -v v="$WANT_VERSION" '$1 == v')"
fi
[[ -n "$ENTRY" ]] || die "version '$WANT_VERSION' not found in the $ARCH index"

read -r VERSION FILENAME EXPECTED_SHA <<<"$ENTRY"
DEB="$OUT_DIR/$(basename "$FILENAME")"

if [[ -f "$DEB" && "$(sha256_of "$DEB")" == "$EXPECTED_SHA" ]]; then
  log "Using cached $DEB"
else
  log "Downloading claude-desktop $VERSION"
  fetch "$APT_URL/$FILENAME" "$WORK/package.deb"
  [[ "$(sha256_of "$WORK/package.deb")" == "$EXPECTED_SHA" ]] || die "SHA256 mismatch for $FILENAME"
  mv "$WORK/package.deb" "$DEB"
fi

echo "$DEB"
