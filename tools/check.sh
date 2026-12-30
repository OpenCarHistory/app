#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="${XDG_CACHE_HOME:-$HOME/.cache}/opencarhistory/3.50.4/flutter/bin:$PATH" FLUTTER_SUPPRESS_ANALYTICS=true
python3 -B tools/test_templates.py
python3 -B tools/test_catalog.py
python3 -B tools/test_workflow.py
python3 -B tools/test_setup.py
python3 tools/catalog.py
python3 -B tools/test_recalls.py
python3 -B tools/recalls.py
python3 -B tools/test_browser_checks.py
dart format --output=none --set-exit-if-changed lib test
flutter --no-version-check analyze --no-pub
flutter --no-version-check test --no-pub
repo="${GITHUB_REPOSITORY:-owner/opencarhistory}"
slug="${repo##*/}"
[[ "$slug" =~ ^[A-Za-z0-9._-]+$ && "$slug" != "." && "$slug" != ".." ]] || exit 2
base="/$slug/"
if [[ "$slug" == *.github.io ]]; then base="/"; fi
flutter --no-version-check build web --no-pub --release --base-href "$base" --no-web-resources-cdn --no-wasm-dry-run
python3 -B tools/test_notices.py
python3 -B tools/test_sample_sources.py
python3 -B tools/test_sample_recent.py
python3 -B tools/test_compare_recalls.py
python3 -B tools/test_candidate.py
python3 -B tools/test_engine.py
python3 -B tools/notices.py
python3 -B tools/offline.py
