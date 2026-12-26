"""Vérifie les mentions locales du build et attribue les deux polices distribuées."""
import json
from pathlib import Path
from urllib.parse import unquote, urlparse

SEPARATOR = "\n" + "-" * 80 + "\n"
MARKER = SEPARATOR + "Polices distribuées avec OpenCarHistory\n"


def runtime_packages(graph):
    packages = {p["name"]: p for p in graph["packages"]}
    pending = list(graph["roots"])
    seen = set()
    while pending:
        name = pending.pop()
        if name in seen:
            continue
        seen.add(name)
        pending.extend(packages[name]["dependencies"])
    return seen.difference(graph["roots"])


def verify_packages(notices, names, paths):
    for name in sorted(names):
        root = paths[name]
        if name == "flutter_localizations":
            # Paquet du SDK sans fichier LICENSE propre.
            root = paths["flutter"].parents[1]
        license_text = (root / "LICENSE").read_text(encoding="utf-8").strip()
        texts = [license_text]
        if name == "sky_engine":
            # Flutter regroupe sous plusieurs noms les mêmes notices du moteur.
            texts = [block.partition("\n\n")[2].strip() for block in license_text.split(SEPARATOR)]
        if any(not text or text not in notices for text in texts):
            raise ValueError(f"Mention absente ou illisible pour {name}")


def supplement(notices, fonts):
    notices = notices.partition(MARKER)[0]
    icons = (fonts / "MaterialIcons_LICENSE.txt").read_text(encoding="utf-8").strip()
    roboto = (fonts / "Roboto_LICENSE.txt").read_text(encoding="utf-8").strip()
    if not icons.startswith("Attribution 4.0 International") or not roboto.startswith("Apache License"):
        raise ValueError("Revoir les attributions des polices du SDK Flutter")
    if roboto not in notices:
        raise ValueError("Licence de Roboto absente des mentions Flutter")
    return f"""{notices}{MARKER}
Roboto Regular · Copyright 2011 Google Inc. All Rights Reserved.
Apache License 2.0 · https://www.apache.org/licenses/LICENSE-2.0
Texte inclus dans les mentions ci-dessus.

Material Icons · Copyright 2019 Google LLC. All Rights Reserved.
https://github.com/google/material-design-icons
Sous-ensemble des glyphes généré par Flutter à partir de MaterialIcons-Regular.otf.
Licence fournie par le SDK · https://creativecommons.org/licenses/by/4.0/

{icons}
"""


def prepare(root):
    config = root / ".dart_tool"
    graph = json.loads((config / "package_graph.json").read_text())
    packages = json.loads((config / "package_config.json").read_text())["packages"]
    paths = {p["name"]: config / unquote(urlparse(p["rootUri"]).path) for p in packages}
    names = runtime_packages(graph)
    output = root / "build/web/assets/NOTICES"
    original = output.read_text(encoding="utf-8").partition(MARKER)[0]
    verify_packages(original, names, paths)
    fonts = paths["flutter"].parents[1] / "bin/cache/artifacts/material_fonts"
    output.write_text(supplement(original, fonts), encoding="utf-8")
    print(f"Mentions de {len(names)} dépendances vérifiées, deux polices créditées.")


if __name__ == "__main__":
    prepare(Path.cwd())
