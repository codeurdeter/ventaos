#!/usr/bin/env bash
set -euo pipefail
[[ $EUID -ne 0 ]] || exit 1
cd "$(dirname "$0")/.."
src=files/system
config=${XDG_CONFIG_HOME:-$HOME/.config}
backup="$HOME/.local/state/vantaos/original"
mkdir -p "$config/hypr" "$config/systemd/user" "$backup"
save() {
  local target=$1 relative
  relative=${target#"$HOME"/}
  if [[ -e "$target" || -L "$target" ]] && [[ ! -e "$backup/$relative" && ! -L "$backup/$relative" ]]; then
    mkdir -p "$(dirname "$backup/$relative")"
    cp -a -- "$target" "$backup/$relative"
  fi
}
put() { save "$2"; install -Dm644 "$1" "$2"; }
put /etc/vanta/hyprland.lua "$config/hypr/hyprland.lua"
# Legacy configs can coexist; explicit Lua config is used by supported Hyprland.
# Do not delete the original session or personal data.
for f in user-dirs.conf user-dirs.dirs; do save "$config/$f"; done
/usr/local/bin/vanta-home
systemctl --user mask xdg-user-dirs-update.service
for f in "$src"/usr/lib/systemd/user/*.service "$src"/usr/lib/systemd/user/*.timer; do
  put "$f" "$config/systemd/user/$(basename "$f")"
done
systemctl --user daemon-reload
systemctl --user enable rclone-drive.service
systemctl --user enable --now vanta-flatpak-update.timer
mkdir -p "$config/foot" "$config/gtk-3.0" "$config/gtk-4.0"
for pair in "foot.ini:foot/foot.ini" "gtk-settings.ini:gtk-3.0/settings.ini" "gtk-settings.ini:gtk-4.0/settings.ini"; do
  from=${pair%%:*}; to=${pair#*:}
  [[ -e "$config/$to" ]] || install -Dm644 "/etc/vanta/$from" "$config/$to"
done
[[ -e "$HOME/.tmux.conf" ]] || install -m644 /etc/vanta/tmux.conf "$HOME/.tmux.conf"
flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
mapfile -t apps < <(grep -Ev '^([[:space:]]*#|[[:space:]]*$)' packages/flatpaks.txt)
flatpak install --user --noninteractive -y flathub "${apps[@]}"
echo "Original user configs backed up in $backup"
