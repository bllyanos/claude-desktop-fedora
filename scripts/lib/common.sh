#!/usr/bin/env bash
# Shared constants and helpers for the build scripts. Source this, don't run it.

REPO_URL="https://downloads.claude.ai/claude-desktop"
APT_URL="$REPO_URL/apt/stable"
SIGNING_KEY_URL="$REPO_URL/key.asc"
# Anthropic Claude Code Release Signing <security@anthropic.com>, as published
# in https://code.claude.com/docs/en/desktop-linux
SIGNING_KEY_FPR="31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE"

log() { echo "==> $*" >&2; }

die() {
  echo "error: $*" >&2
  exit 1
}

need_cmd() {
  command -v "$1" >/dev/null 2>&1 || die "missing command '$1' (try: sudo dnf install ${2:-$1})"
}

# Debian architecture name for the machine we are building on.
deb_arch() {
  case "$(uname -m)" in
    x86_64) echo amd64 ;;
    aarch64) echo arm64 ;;
    *) die "unsupported architecture: $(uname -m) (Anthropic publishes amd64 and arm64 only)" ;;
  esac
}

sha256_of() {
  sha256sum "$1" | cut -d' ' -f1
}
