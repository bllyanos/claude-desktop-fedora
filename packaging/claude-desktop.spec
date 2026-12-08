# Repackages Anthropic's official claude-desktop .deb as an RPM.
# The payload is a prebuilt Electron app: nothing to compile, strip or debuginfo.
# Build with scripts/build-rpm.sh, which supplies pkg_version and pkg_data.

%global debug_package %{nil}
%global __os_install_post %{nil}
%global _build_id_links none

%global appdir %{_prefix}/lib/claude-desktop

# Bundled libraries are found through the binary's RPATH, not the system.
%global __requires_exclude ^lib(ffmpeg|vulkan|vk_swiftshader)\\.so
%global __provides_exclude_from ^%{appdir}/

Name:           claude-desktop
Version:        %{pkg_version}
Release:        1%{?dist}
Summary:        Desktop application for Claude.ai
License:        LicenseRef-Proprietary
URL:            https://claude.ai
Source0:        %{pkg_data}

ExclusiveArch:  x86_64 aarch64

BuildRequires:  tar

# Not found by the ELF scanner: dlopen'ed, or needed as programs/services.
Requires:       gtk3
Requires:       nss
Requires:       at-spi2-core
Requires:       libdrm
Requires:       libnotify
Requires:       libsecret
Requires:       libuuid
Requires:       libXtst
Requires:       libxcb
Requires:       mesa-libgbm
Requires:       pipewire-libs
Requires:       hicolor-icon-theme
Requires:       xdg-utils
Requires:       xdg-desktop-portal
Requires:       (xdg-desktop-portal-gtk or xdg-desktop-portal-gnome or xdg-desktop-portal-kde)
# Move-to-trash backend: any of gio (glib2), kde-cli-tools, trash-cli, gvfs.
Requires:       (glib2 or kde-cli-tools or trash-cli or gvfs)

Recommends:     alsa-lib
Recommends:     libayatana-appindicator-gtk3
Recommends:     ca-certificates
Recommends:     (gnome-keyring or plasma-workspace)
Recommends:     bubblewrap
Recommends:     socat
Recommends:     openssh-clients
Recommends:     gjs
# Cowork runs tasks in a QEMU/KVM virtual machine (virtiofsd is bundled).
%ifarch x86_64
Recommends:     qemu-system-x86
Recommends:     edk2-ovmf
%else
Recommends:     qemu-system-aarch64
Recommends:     edk2-aarch64
%endif

%description
Claude desktop app: Chat, Cowork and Claude Code in a native window.

This package is a repackaging of the official .deb published by Anthropic at
https://downloads.claude.ai/claude-desktop. It is not an official Anthropic
RPM and is not endorsed or supported by Anthropic.

%prep
%setup -c -T
mkdir root
tar -xf %{SOURCE0} -C root --no-same-owner

%build

%install
# Maintainer scripts of the .deb register these at install time; an RPM can
# simply ship them. Anything touching apt or AppArmor does not apply to Fedora.
install -d %{buildroot}%{_prefix}
cp -a root/usr/. %{buildroot}%{_prefix}/
chmod 4755 %{buildroot}%{appdir}/chrome-sandbox

install -Dpm0644 %{buildroot}%{appdir}/resources/gnome-search-provider/com.anthropic.Claude.search-provider.ini \
    %{buildroot}%{_datadir}/gnome-shell/search-providers/com.anthropic.Claude.search-provider.ini
install -Dpm0644 %{buildroot}%{appdir}/resources/gnome-search-provider/com.anthropic.Claude.SearchProvider.service \
    %{buildroot}%{_datadir}/dbus-1/services/com.anthropic.Claude.SearchProvider.service
install -Dpm0644 %{buildroot}%{appdir}/resources/linux-mime/com.anthropic.Claude.xml \
    %{buildroot}%{_datadir}/mime/packages/com.anthropic.Claude.xml

# Only newer builds ship the `ccd` terminal launcher; link it when present.
echo %{_bindir}/claude-desktop > files.list
if [ -x %{buildroot}%{appdir}/resources/bin/ccd ]; then
    ln -s ../lib/claude-desktop/resources/bin/ccd %{buildroot}%{_bindir}/ccd
    echo %{_bindir}/ccd >> files.list
fi
# Newer builds also ship a legacy pixmaps icon.
if [ -e %{buildroot}%{_datadir}/pixmaps/claude-desktop.png ]; then
    echo %{_datadir}/pixmaps/claude-desktop.png >> files.list
fi

install -Dpm0644 root/usr/share/doc/claude-desktop/copyright %{buildroot}%{_licensedir}/%{name}/copyright
rm -rf %{buildroot}%{_datadir}/doc %{buildroot}%{_datadir}/lintian

%files -f files.list
%defattr(-,root,root,-)
%license %{_licensedir}/%{name}/copyright
%{appdir}
%{_datadir}/applications/com.anthropic.Claude.desktop
%{_datadir}/icons/hicolor/*/apps/claude-desktop.png
%{_datadir}/gnome-shell/search-providers/com.anthropic.Claude.search-provider.ini
%{_datadir}/dbus-1/services/com.anthropic.Claude.SearchProvider.service
%{_datadir}/mime/packages/com.anthropic.Claude.xml

%changelog
* Mon Oct 19 2026 Billy Editiano <billy.saputra@fineksi.com> - %{pkg_version}-1
- Repackage the official Anthropic .deb for Fedora
