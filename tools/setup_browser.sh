#!/usr/bin/env bash
# Install the pinned Chromium, Playwright and pypdf used by tools/check_browser.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
version=159.0.8154.112
checksum=6b10f4a9d82f26bff4c2ad4884f3ff955245de7cd8c9ec0745eee485fdd2f4eb
# The folder name follows these two files, so a new pin never reuses an old copy.
pins=$(cat tools/setup_browser.sh tools/browser-requirements.txt | sha256sum)
root="${XDG_CACHE_HOME:-$HOME/.cache}/opencarhistory/browser-${pins:0:12}"
if [[ $(uname -sm) != "Linux x86_64" ]]; then
  echo "The pinned browser is for Linux x86_64. Elsewhere, run the tools/check_*.py scripts one by one." >&2
  exit 1
fi
if [[ ! -f "$root/ready" ]]; then
  mkdir -p "$root"
  tmp=$(mktemp -d "$root/download.XXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  # --retry alone gives up when a transfer is cut off (curl errors 18 and 56).
  curl -fsSL --retry 3 --retry-all-errors "https://storage.googleapis.com/chrome-for-testing-public/$version/linux64/chrome-linux64.zip" -o "$tmp/chromium.zip"
  echo "$checksum  $tmp/chromium.zip" | sha256sum -c -
  unzip -q "$tmp/chromium.zip" -d "$tmp"
  rm -rf "$root/chrome-linux64"
  mv "$tmp/chrome-linux64" "$root/chrome-linux64"
  python3 -m venv --clear "$root/python"
  "$root/python/bin/python" -m pip install --quiet --disable-pip-version-check \
    --require-hashes --only-binary :all: --no-deps -r tools/browser-requirements.txt
  touch "$root/ready"
fi
echo "Browser checks ready · Chromium $version"
