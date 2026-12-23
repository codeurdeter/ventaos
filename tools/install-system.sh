#!/usr/bin/env bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo 'Root required'; exit 1; }
cd "$(dirname "$0")/.."
src=files/system
# Do not overwrite pre-existing commands/config belonging to other projects.
install -d /usr/local/bin /usr/local/share/vanta-bar /etc/vanta /var/lib/vantaos
chmod 700 /var/lib/vantaos
backup=/var/lib/vantaos/original
install -d -m700 "$backup"
save() {
  local target=$1 original="$backup$1"
  if [[ ! -e "$original" && ! -L "$original" && ( -e "$target" || -L "$target" ) ]]; then
    install -d -m700 "$(dirname "$original")"
    cp -a -- "$target" "$original"
  fi
}
for f in "$src"/usr/bin/vanta-* "$src"/usr/bin/install-hearthstone; do
  name=$(basename "$f")
  target="/usr/local/bin/$name"
  save "$target"
  # Preserve executable paths in the source while relocating for Atomic.
  sed -e 's@/usr/share/vanta-bar@/usr/local/share/vanta-bar@g' \
      -e 's@/usr/share/vanta-tab-bridge@/usr/local/share/vanta-tab-bridge@g' "$f" > "$target.tmp"
  chmod 755 "$target.tmp"; mv -fT "$target.tmp" "$target"
done
for f in "$src"/usr/share/vanta-bar/*; do
  target=/usr/local/share/vanta-bar/$(basename "$f")
  save "$target"; install -m644 "$f" "$target"
done
for f in "$src"/etc/vanta/*; do
  target=/etc/vanta/$(basename "$f")
  save "$target"; install -m644 "$f" "$target"
done
# Permanent extension identity is local to this machine, not a CI secret.
key=/var/lib/vantaos/chrome.key
umask 077
if [[ ! -s "$key" ]]; then
  tmp=$(mktemp /var/lib/vantaos/chrome.XXXXXX)
  openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$tmp"
  mv -fT "$tmp" "$key"
fi
chmod 600 "$key"
openssl rsa -in "$key" -check -noout >/dev/null
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
VANTA_CRX_KEY_FILE="$key" python3 "$src/usr/share/vanta-tab-bridge-src/build.py" "$src/usr/share/vanta-tab-bridge-src" "$stage"
chmod -R a+rX "$stage"
chmod 755 "$stage"
install -d -m755 /usr/local/share/vanta-tab-bridge
cp -a "$stage/." /usr/local/share/vanta-tab-bridge/
policy=/etc/opt/chrome/policies/managed/vanta-os.json
save "$policy"
install -Dm644 "$stage/policy.json" "$policy"
# Keep upstream OS updates, firewall, SSH, display manager and power daemon unchanged.
# Tailscale is a normal service; no authentication is performed here.
systemctl enable --now tailscaled.service
