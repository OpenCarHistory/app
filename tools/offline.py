"""Génère le service worker uniquement à partir des fichiers publics du build."""
import hashlib
import json
from pathlib import Path

# Aucune découverte récursive de fichiers. Les modules de débogage et autres
# variantes du moteur ne sont pas requis par notre configuration CanvasKit.
PUBLIC = (
    "manifest.webmanifest", "icons/icon-180.png", "icons/icon-192.png", "icons/icon-512.png",
    "index.html", "flutter_bootstrap.js", "main.dart.js", "print.js", "offline.js",
    "assets/AssetManifest.bin.json", "assets/FontManifest.json", "assets/NOTICES",
    "assets/assets/ademe.json", "assets/fonts/MaterialIcons-Regular.otf",
    "assets/fonts/fallback/Roboto-Regular.ttf",
    "assets/packages/material_ui/shaders/ink_sparkle.frag",
    "assets/shaders/ink_sparkle.frag", "assets/shaders/stretch_effect.frag",
    "canvaskit/canvaskit.js", "canvaskit/canvaskit.wasm",
    "canvaskit/chromium/canvaskit.js", "canvaskit/chromium/canvaskit.wasm",
)


def generate(root):
    template = Path(__file__).with_name("worker.js").read_bytes()
    records = {}
    for name in PUBLIC:
        path = root / name
        if path.is_symlink() or not path.is_file() or not path.resolve().is_relative_to(root.resolve()):
            raise ValueError(f"Ressource publique indisponible · {name}")
        data = path.read_bytes()
        if not data:
            raise ValueError(f"Ressource vide · {name}")
        records[name] = hashlib.sha256(data).hexdigest()
    assets = json.dumps(records, sort_keys=True, indent=2).encode()
    version = hashlib.sha256(template + assets).hexdigest()
    prefix = f'const VERSION = "{version}";\nconst PUBLIC = '.encode()
    (root / "och-worker.js").write_bytes(prefix + assets + b";\n" + template)
    return version


if __name__ == "__main__":
    print("Cache public", generate(Path("build/web"))[:12])
