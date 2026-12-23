#!/usr/bin/env bash
set -euo pipefail
chmod 0755 /usr/bin/vanta-* /usr/libexec/vanta/* /usr/bin/install-hearthstone /usr/bin/godot4 /usr/bin/{claude,codex,grok}
test -s /usr/share/vanta-tab-bridge/extension-id
test -s /usr/share/vanta-tab-bridge/policy.json
rm -rf /usr/share/vanta-tab-bridge-src
install -Dm644 /usr/share/vanta-tab-bridge/policy.json /etc/opt/chrome/policies/managed/vanta-os.json
install -Dm644 /etc/vanta/user-dirs.conf /etc/xdg/user-dirs.conf
# No public image auto-login, fixed username, default password or automatic SSH access.
systemctl enable NetworkManager.service firewalld.service tailscaled.service bluetooth.service tlp.service vanta-firewall.service thermald.service vanta-dell-profile.service fstrim.timer
systemctl enable tlp-pd.service
systemctl mask power-profiles-daemon.service
systemctl disable sshd.service
systemctl set-default graphical.target
systemctl --global mask xdg-user-dirs-update.service
systemctl --global enable rclone-drive.service vanta-flatpak-update.timer
# Only remove empty template directories, never existing users' files.
for name in Desktop Documents Downloads Music Pictures Public Templates Videos; do rmdir "/etc/skel/$name" 2>/dev/null || true; done
dconf update
# Keep the upstream update mechanism if present; otherwise configure rpm-ostree staging.
if ! systemctl is-enabled ublue-update.timer >/dev/null 2>&1 && ! systemctl is-enabled bootc-fetch-apply-updates.timer >/dev/null 2>&1; then
  if systemctl list-unit-files rpm-ostreed-automatic.timer --no-legend | grep -q '^rpm-ostreed-automatic.timer'; then
    install -d /etc/rpm-ostreed.conf.d
    printf '[Daemon]\nAutomaticUpdatePolicy=stage\n' > /etc/rpm-ostreed.conf.d/90-vanta.conf
    # rpm-ostreed.conf is the primary config; set the policy there as well.
    python3 - <<'PY'
import configparser,pathlib
p=pathlib.Path('/etc/rpm-ostreed.conf'); c=configparser.ConfigParser(); c.optionxform=str
c.read(p)
if not c.has_section('Daemon'): c.add_section('Daemon')
c.set('Daemon','AutomaticUpdatePolicy','stage')
with p.open('w') as f: c.write(f)
PY
    systemctl enable rpm-ostreed-automatic.timer
  else
    echo 'No supported upstream OS update timer found' >&2; exit 1
  fi
fi
# Basic runtime prerequisites checked before publication.
for binary in Hyprland google-chrome-stable code vanta-bar rclone podman flatpak tlpctl; do command -v "$binary"; done
command -v qs || command -v quickshell
