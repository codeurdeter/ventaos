#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Private key exists only outside the build context, on the CI runner.
[[ -n ${VANTA_CRX_KEY:-} ]] || { echo 'Missing VANTA_CRX_KEY secret' >&2; exit 1; }
umask 077
key=$(mktemp)
trap 'rm -f "$key"' EXIT
printf '%s\n' "$VANTA_CRX_KEY" > "$key"
unset VANTA_CRX_KEY
openssl rsa -in "$key" -check -noout >/dev/null
base=files/system/usr/share
rm -rf "$base/vanta-tab-bridge"
VANTA_CRX_KEY_FILE="$key" python3 "$base/vanta-tab-bridge-src/build.py" "$base/vanta-tab-bridge-src" "$base/vanta-tab-bridge"
chmod -R a+rX "$base/vanta-tab-bridge"
