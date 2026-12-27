#!/usr/bin/env bash
# Browser acceptance checks on the build left by tools/check.sh. No download.
set -euo pipefail
cd "$(dirname "$0")/.."
pins=$(cat tools/setup_browser.sh tools/browser-requirements.txt | sha256sum)
root="${XDG_CACHE_HOME:-$HOME/.cache}/opencarhistory/browser-${pins:0:12}"
[[ -f "$root/ready" ]] || { echo "Run bash tools/setup_browser.sh first." >&2; exit 1; }
export CHROMIUM="$root/chrome-linux64/chrome"
"$root/python/bin/python" -B tools/test_dossier_audit.py
"$root/python/bin/python" -B tools/browser_checks.py
