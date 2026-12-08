# claude-desktop-fedora

Automation scripts that repackage Anthropic's official Claude Desktop `.deb`
as an RPM for Fedora, and install it with one command.

Anthropic only publishes Claude Desktop for Debian-based distributions
([docs](https://code.claude.com/docs/en/desktop-linux)). The app is a prebuilt
Electron bundle, so converting it only needs a new spec file and a translation
of the Debian dependencies and maintainer scripts.

> **Unofficial, and no binaries here.** This repo contains only scripts and an
> RPM spec. It does not commit, host or distribute the app or any package built
> from it. The scripts download the `.deb` from Anthropic, verify its signature
> chain, and build the RPM on your machine. The app is proprietary software;
> don't redistribute the RPM. Not supported or endorsed by Anthropic.

## Install

```sh
sudo dnf install rpm-build binutils gnupg2   # once
./install-latest.sh                          # Chat and Claude Code
./install-latest.sh --include-cowork         # also Cowork
```

The script builds the latest RPM, then installs it with `sudo dnf`.

Cowork runs its tasks in a QEMU/KVM virtual machine. `--include-cowork`
installs QEMU and OVMF, adds you to the `kvm` group, and loads `vhost_vsock`
on every boot. Log out and back in afterwards for the group to apply. You can
re-run the script with the flag later to add Cowork to an existing install.

## Build only

```sh
scripts/build-rpm.sh            # latest version
scripts/build-rpm.sh 2.42304.0  # a specific version
```

The RPM lands in `dist/`. `scripts/fetch-deb.sh` verifies the download before
anything is built: pinned Anthropic key fingerprint, then the `Release` / `InRelease`
signature, then the `Packages` hash, then the `.deb` hash.

## What differs from the `.deb`

| `.deb` | RPM |
| --- | --- |
| `Depends`/`Recommends` on Debian names | Same dependencies under Fedora names |
| `postinst` writes an AppArmor profile | Dropped (Fedora uses SELinux; the app runs unconfined) |
| `postinst` registers Anthropic's apt repo | Dropped (no Fedora repo exists, rebuild to update) |
| `postinst` copies the GNOME search provider and MIME XML | Shipped directly as package files |

## Updating

The app does not update itself on Linux. Re-run `./install-latest.sh` when a
new version is published; it skips the build if that version is already in `dist/`.

## Layout

- `install-latest.sh`: build and install
- `scripts/lib/ui.sh`: colored output, step headers, spinner (honors `NO_COLOR`)
- `scripts/lib/common.sh`: shared constants and helpers
- `scripts/lib/cowork.sh`: Cowork packages and KVM host setup
- `scripts/fetch-deb.sh`: download and verify the `.deb`
- `scripts/build-rpm.sh`: extract the payload and run `rpmbuild`
- `packaging/claude-desktop.spec`: the RPM spec
