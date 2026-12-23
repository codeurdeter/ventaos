#!/usr/bin/env bash
# Install VantaOS on an existing Wayblue Hyprland system; never build an image.
set -euo pipefail
cd "$(dirname "$0")"
root=$PWD
[[ $EUID -ne 0 ]] || { echo 'Run as your desktop user, not root.' >&2; exit 1; }
command -v rpm-ostree >/dev/null || { echo 'An rpm-ostree-based Fedora Atomic/Wayblue system is required.' >&2; exit 1; }
command -v Hyprland >/dev/null || { echo 'Install the upstream Wayblue Hyprland edition first.' >&2; exit 1; }
case "${1:-}" in
  ""|--packages-only|--config-only) ;;
  *) echo 'Usage: ./install.sh [--packages-only|--config-only]' >&2; exit 2;;
esac
# Keep upstream OS and update settings. Layer only missing native dependencies.
if [[ ${1:-} != --config-only ]]; then
  sudo install -Dm644 files/system/etc/yum.repos.d/google-chrome.repo /etc/yum.repos.d/google-chrome.repo
  sudo install -Dm644 files/system/etc/yum.repos.d/vscode.repo /etc/yum.repos.d/vscode.repo
  mapfile -t packages < <(grep -Ev '^([[:space:]]*#|[[:space:]]*$)' packages/native.txt)
  missing=()
  for p in "${packages[@]}"; do
    case "$p" in
      wget) command -v wget >/dev/null && continue ;;
      nodejs) command -v node >/dev/null && continue ;;
      npm) command -v npm >/dev/null && continue ;;
    esac
    rpm -q --whatprovides "$p" >/dev/null 2>&1 || missing+=("$p")
  done
  if (( ${#missing[@]} )); then
    printf 'Missing native RPMs: %s\n' "${missing[*]}"
    sudo rpm-ostree install --idempotent "${missing[@]}"
    pending=$(rpm-ostree status --json | python3 -c 'import json,sys; print(any(d.get("staged") for d in json.load(sys.stdin)["deployments"]))')
    if [[ "$pending" == True ]]; then
      echo 'Reboot to activate the pending deployment, then run ./install.sh again.'
      exit 0
    fi
    echo 'No staged deployment. Not requesting another reboot.'
    echo 'Use the current repository: https://github.com/codeurdeter/vantaos' >&2
    exit 1
  fi
fi
[[ ${1:-} != --packages-only ]] || exit 0
version=$(rpm -q --qf '%{VERSION}' hyprland)
python3 - "$version" <<'PY'
import re,sys
m=re.match(r'\d+\.\d+(?:\.\d+)?',sys.argv[1])
if not m or tuple(map(int,m.group().split('.'))) < (0,57):
    raise SystemExit('Hyprland >=0.57 is required for the existing Lua configuration.')
PY
for cmd in google-chrome-stable code python3 openssl rclone flatpak podman; do
  command -v "$cmd" >/dev/null || { echo "Missing runtime: $cmd" >&2; exit 1; }
done
command -v qs >/dev/null || command -v quickshell >/dev/null || { echo 'Quickshell missing' >&2; exit 1; }
# Root-owned data lives in writable persistent paths, not immutable /usr.
sudo bash "$root/tools/install-system.sh"
bash "$root/tools/install-user.sh"
echo 'VantaOS configured. Log out and back into the existing Hyprland session.'
echo 'For Google Drive: rclone config (remote name google), then systemctl --user start rclone-drive.service.'
