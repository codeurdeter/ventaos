#!/usr/bin/env bash
set -euo pipefail
# Do not install/replace the kernel, compositor, Mesa or codec stack from other repos.
# Wayblue is the upstream authority for those packages.
release=$(rpm -E %fedora)
dnf -y install ca-certificates curl
if ! rpm -q tailscale >/dev/null 2>&1; then
  curl -fsSL "https://pkgs.tailscale.com/stable/fedora/${release}/tailscale.repo" -o /etc/yum.repos.d/tailscale.repo || curl -fsSL https://pkgs.tailscale.com/stable/fedora/tailscale.repo -o /etc/yum.repos.d/tailscale.repo
fi
# Remove specifically unwanted RPM apps only if present; never autoremove dependencies.
mapfile -t unwanted < <(rpm -qa --qf '%{NAME}\n' | grep -E '^(firefox($|-)|chromium($|-)|libreoffice($|-)|thunderbird($|-)|abiword$|gnumeric$)' | sort -u || true)
if ((${#unwanted[@]})); then dnf -y --setopt=clean_requirements_on_remove=False remove "${unwanted[@]}"; fi
# Use Wayblue's existing COPR and repositories for compositor-related packages.
# BlueBuild's optfix handles native packages under /opt.
dnf -y --setopt=install_weak_deps=False install \
 google-chrome-stable code quickshell hyprsunset grim slurp wl-clipboard wf-recorder \
 brightnessctl libnotify dconf foot tmux rclone fuse3 NetworkManager-tui firewalld \
 tailscale openssh-server thermald fwupd bluez blueman upower udisks2 gvfs flatpak \
 pavucontrol alsa-utils xdg-utils xdg-user-dirs shared-mime-info pcmanfm file-roller \
 unzip zip rsync wget smartmontools nvme-cli usbutils pciutils evtest libinput-utils \
 libva-utils vulkan-tools git jq ripgrep btop python3 nodejs npm openssl podman \
 podman-compose buildah skopeo shadow-utils-subid gamescope mangohud gamemode waydroid \
 gnome-keyring polkit-gnome gh
command -v ffmpeg >/dev/null || dnf -y install ffmpeg-free
# TLP and PPD must not compete. Do not remove the desktop's dependencies silently.
# Mask PPD only when TLP is enabled below.
for p in power-profiles-daemon tuned-ppd; do
  if rpm -q "$p" >/dev/null 2>&1; then dnf -y --setopt=clean_requirements_on_remove=False remove "$p"; fi
done
dnf -y --setopt=install_weak_deps=False install tlp tlp-pd
version=$(rpm -q --qf '%{VERSION}' hyprland)
python3 - "$version" <<'PY'
import re,sys
v=tuple(map(int,re.match(r'\d+\.\d+(?:\.\d+)?',sys.argv[1]).group().split('.')))
assert v >= (0,57), f'Vanta Lua API requires Hyprland >=0.57, upstream has {sys.argv[1]}'
PY
