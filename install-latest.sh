#!/usr/bin/env bash
# Build the latest Claude Desktop RPM from Anthropic's official .deb and install it.
#
# Usage: ./install-latest.sh [--include-cowork]
#   --include-cowork  also install QEMU/OVMF and set up KVM access for Cowork
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$ROOT/scripts/lib/common.sh"
source "$ROOT/scripts/lib/cowork.sh"

INCLUDE_COWORK=false
for arg in "$@"; do
  case "$arg" in
    --include-cowork) INCLUDE_COWORK=true ;;
    -h | --help)
      sed -n '2,5p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *) die "unknown option: $arg (see --help)" ;;
  esac
done

[[ $EUID -ne 0 ]] || die "run as your regular user; sudo is used where needed"
need_cmd dnf
need_cmd sudo

if $INCLUDE_COWORK; then MODE="with Cowork (QEMU/KVM)"; else MODE="without Cowork"; fi
banner "Claude Desktop for Fedora" "Unofficial repackaging of Anthropic's .deb, installing $MODE"

RPM="$("$ROOT/scripts/build-rpm.sh" latest)"

step "Installing $(basename "$RPM")"
info "dnf will ask for your sudo password and for confirmation"
if $INCLUDE_COWORK; then
  # Named explicitly: dnf skips weak dependencies of an already-installed package.
  # shellcheck disable=SC2046
  sudo dnf install "$RPM" $(cowork_packages)
  step "Setting up Cowork"
  NEEDS_RELOGIN="$(setup_cowork_host)"
else
  # shellcheck disable=SC2046
  sudo dnf install $(cowork_excludes) "$RPM"
  NEEDS_RELOGIN=""
fi

printf '\n%s%s✔ Claude Desktop is installed%s\n' "$BOLD" "$GREEN" "$RESET" >&2
info "Launch Claude from your app launcher, or run: claude-desktop"
if ! $INCLUDE_COWORK; then
  info "Cowork was left out. Add it later with: ./install-latest.sh --include-cowork"
fi
if [[ "$NEEDS_RELOGIN" == relogin ]]; then
  warn "Log out and back in for the kvm group to take effect, then restart the app"
fi
