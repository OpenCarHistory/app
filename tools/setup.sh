#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=3.50.4
root="${XDG_CACHE_HOME:-$HOME/.cache}/opencarhistory/$version"
if [[ $(uname -sm) != "Linux x86_64" ]]; then
  echo "Utilise Flutter $version pour ta plateforme et lance flutter pub get." >&2
  exit 1
fi
if [[ ! -x "$root/flutter/bin/flutter" ]]; then
  mkdir -p "$root"
  tmp=$(mktemp -d "$root/download.XXXXXX")
  trap 'rm -rf "$tmp"' EXIT
  curl -fsSL --retry 3 "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${version}-stable.tar.xz" -o "$tmp/flutter.tar.xz"
  echo "42e2c5ae1fb14b1653570b17d5f7b30d11cc3fb412d03e695ef8150bb8abf468  $tmp/flutter.tar.xz" | sha256sum -c -
  tar -xf "$tmp/flutter.tar.xz" -C "$tmp"
  mv "$tmp/flutter" "$root/flutter"
fi
export PATH="$root/flutter/bin:$PATH" FLUTTER_SUPPRESS_ANALYTICS=true
export FLUTTER_ROOT="$root/flutter"
dart_bin="$FLUTTER_ROOT/bin/cache/dart-sdk/bin/dart"
if compgen -G "$FLUTTER_ROOT/.pub-preload-cache/*.tar.gz" >/dev/null; then
  "$dart_bin" pub cache preload "$FLUTTER_ROOT"/.pub-preload-cache/*.tar.gz
fi
"$dart_bin" pub --directory "$FLUTTER_ROOT/packages/flutter_tools" get --offline || "$dart_bin" pub --directory "$FLUTTER_ROOT/packages/flutter_tools" get
flutter --no-version-check pub get --offline --enforce-lockfile || flutter --no-version-check pub get --enforce-lockfile
python3 tools/catalog.py
