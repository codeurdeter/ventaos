#!/usr/bin/env bash
set -euo pipefail
iso=$(realpath "$1"); out=$2
mkdir -p "$out"
(cd "$(dirname "$iso")"; sha256sum "$(basename "$iso")") > "$out/SHA256SUMS"
# GitHub Releases accepts files strictly smaller than 2 GiB.
if (( $(stat -c %s "$iso") < 2147483648 )); then
  cp "$iso" "$out/VantaOS.iso"
else
  split -b 1900M -d -a 3 "$iso" "$out/VantaOS.iso.part-"
  cp "$(dirname "$0")/join-iso.sh" "$(dirname "$0")/join-iso.ps1" "$out/"
fi
