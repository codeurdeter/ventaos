#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
shopt -s nullglob
parts=(VantaOS.iso.part-*)
((${#parts[@]})) || { echo 'No parts found'; exit 1; }
cat "${parts[@]}" > VantaOS.iso
sha256sum -c SHA256SUMS
