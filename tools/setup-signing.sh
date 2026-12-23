#!/usr/bin/env bash
# One-time signing bootstrap; do not rotate existing secrets.
set -euo pipefail
umask 077
repo=codeurdeter/ventaos
for cmd in gh cosign openssl base64; do
  command -v "$cmd" >/dev/null || { echo "Missing dependency: $cmd" >&2; exit 1; }
done
gh auth status --hostname github.com || gh auth login --hostname github.com --web
[[ "$(gh api user --jq .login)" == codeurdeter ]] || { echo "Log in as codeurdeter first." >&2; exit 1; }
names=$(gh secret list -R "$repo" --app actions --json name --jq '.[].name')
rootfiles=$(gh api "repos/$repo/contents?ref=main" --jq '.[].name')
has_secret() { grep -Fxq "$1" <<< "$names"; }
has_public() { grep -Fxq cosign.pub <<< "$rootfiles"; }
if has_secret SIGNING_SECRET && has_secret VANTA_CRX_KEY && has_public; then
  echo "Signing setup already exists. No key changes."
  gh workflow run build.yml -R "$repo" --ref main
  exit
fi
keydir="$HOME/.config/vantaos-signing"
mkdir -p "$keydir"
chmod 700 "$keydir"
cd "$keydir"
if has_secret SIGNING_SECRET || has_public; then
  [[ -s cosign.key && -s cosign.pub ]] || { echo "Existing OS signature setup found. Restore its original local keys before proceeding." >&2; exit 1; }
fi
if has_secret VANTA_CRX_KEY; then
  [[ -s chrome.key ]] || { echo "Existing Chrome signature secret found. Restore its original key before proceeding." >&2; exit 1; }
fi
if [[ -e cosign.key || -e cosign.pub ]]; then
  [[ -s cosign.key && -s cosign.pub ]] || { echo "Incomplete local cosign pair; restore it first." >&2; exit 1; }
else
  COSIGN_PASSWORD='' cosign generate-key-pair
fi
if [[ ! -e chrome.key ]]; then
  openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out chrome.key
fi
openssl rsa -in chrome.key -check -noout >/dev/null
if has_public; then
  remote=$(gh api "repos/$repo/contents/cosign.pub?ref=main" --jq .content | tr -d '\r\n' | base64 -d)
  [[ "$remote" == "$(cat cosign.pub)" ]] || { echo "Public key mismatch. Refusing to change signing identity." >&2; exit 1; }
fi
if ! has_secret SIGNING_SECRET; then
  gh secret set SIGNING_SECRET -R "$repo" --app actions < cosign.key
fi
if ! has_secret VANTA_CRX_KEY; then
  gh secret set VANTA_CRX_KEY -R "$repo" --app actions < chrome.key
fi
if ! has_public; then
  gh api --method PUT "repos/$repo/contents/cosign.pub" \
    -f branch=main -f message='Configure VantaOS public signing key' \
    -f content="$(base64 < cosign.pub | tr -d '\r\n')" --jq .commit.sha
else
  gh workflow run build.yml -R "$repo" --ref main
fi
echo "Signing configured. Back up $keydir securely. Check https://github.com/$repo/actions"
