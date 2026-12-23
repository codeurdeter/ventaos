#!/usr/bin/env bash
# Standalone Vanta prototype; no root, no OS/profile modification.
set -euo pipefail
cd "$(dirname "$0")/.."
if [[ $# != 1 || ! "$1" =~ ^[a-p]{32}$ ]]; then
  echo 'Usage: ./linux/start.sh CHROME_EXTENSION_ID' >&2; exit 2
fi
[[ -n ${HYPRLAND_INSTANCE_SIGNATURE:-} ]] || { echo 'Start inside Hyprland.' >&2; exit 1; }
for cmd in python3 hyprctl google-chrome-stable; do command -v "$cmd" >/dev/null || { echo "Missing: $cmd" >&2; exit 1; }; done
qs=$(command -v qs || command -v quickshell)
data=${XDG_CONFIG_HOME:-$HOME/.config}/vanta
install -d -m700 "$data"
printf '%s\n' "$1" > "$data/extension-id"
export VANTA_STANDALONE=1 VANTA_BRIDGE_ROOT="$data"
export VANTA_SETTINGS_PATH="$data/settings.json"
export VANTA_BRIDGE_SCRIPT="$PWD/files/system/usr/share/vanta-bar/bridge.py"
export VANTA_UI_TOKEN=$(python3 -c 'import secrets; print(secrets.token_hex(32))')
exec "$qs" -p "$PWD/files/system/usr/share/vanta-bar/shell.qml"
