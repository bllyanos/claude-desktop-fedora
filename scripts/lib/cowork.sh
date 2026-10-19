#!/usr/bin/env bash
# Host setup for Cowork, which runs tasks in a QEMU/KVM virtual machine.
# Source this, don't run it. Needs common.sh.

# Packages the app lists as recommended for Cowork on this architecture.
# virtiofsd is bundled with the app.
cowork_packages() {
  case "$(uname -m)" in
    x86_64) echo "qemu-system-x86 edk2-ovmf" ;;
    aarch64) echo "qemu-system-aarch64 edk2-aarch64" ;;
  esac
}

# Same packages as --exclude options, for installs that leave Cowork out.
cowork_excludes() {
  local pkg
  for pkg in $(cowork_packages); do
    echo "--exclude=$pkg"
  done
}

# Group membership and kernel module Cowork needs. Prints "relogin" when the
# user has to log out and back in for the kvm group to take effect.
setup_cowork_host() {
  local user="$USER"

  [[ -e /dev/kvm ]] || warn "/dev/kvm is missing; enable hardware virtualization in your firmware settings"

  if ! id -nG "$user" | tr ' ' '\n' | grep -qx kvm; then
    info "Adding $user to the kvm group"
    sudo usermod -aG kvm "$user"
    echo relogin
  fi

  info "Loading vhost_vsock now and on every boot"
  sudo modprobe vhost_vsock || warn "could not load vhost_vsock"
  echo vhost_vsock | sudo tee /etc/modules-load.d/vhost_vsock.conf >/dev/null
  ok "KVM access and vhost_vsock configured"
}
