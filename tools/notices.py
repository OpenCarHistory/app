"""Check the local notices in the build and credit the two distributed fonts."""
import json
from pathlib import Path
from urllib.parse import unquote, urlparse

import engine

SEPARATOR = "\n" + "-" * 80 + "\n"
# The credits added below ship with the app, whose interface is in French.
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
            # SDK package without its own LICENSE file.
            root = paths["flutter"].parents[1]
        license_text = (root / "LICENSE").read_text(encoding="utf-8").strip()
        texts = [license_text]
        if name == "sky_engine":
            # Flutter groups the same engine notices under several names.
            texts = [block.partition("\n\n")[2].strip() for block in license_text.split(SEPARATOR)]
        if any(not text or text not in notices for text in texts):
            raise ValueError(f"Missing or unreadable notice for {name}")


def check_notices(notices, graph, paths):
    names = runtime_packages(graph)
    # The app shows the project's own licence from the same file.
    verify_packages(notices, names.union(graph["roots"]), paths)
    return names


def supplement(notices, fonts):
    notices = notices.partition(MARKER)[0]
    icons = (fonts / "MaterialIcons_LICENSE.txt").read_text(encoding="utf-8").strip()
    roboto = (fonts / "Roboto_LICENSE.txt").read_text(encoding="utf-8").strip()
    if not icons.startswith("Attribution 4.0 International") or not roboto.startswith("Apache License"):
        raise ValueError("Review the font attributions in the Flutter SDK")
    if roboto not in notices:
        raise ValueError("Roboto licence missing from the Flutter notices")
    return f"""{notices}{MARKER}
Roboto Regular · Copyright 2011 Google Inc. All Rights Reserved.
Apache License 2.0 · https://www.apache.org/licenses/LICENSE-2.0
Texte inclus dans les mentions ci-dessus.

Material Icons · Copyright 2019 Google LLC. All Rights Reserved.
https://github.com/google/material-design-icons
Sous-ensemble des glyphes généré par Flutter à partir de MaterialIcons-Regular.otf.
Licence fournie par le SDK · https://creativecommons.org/licenses/by/4.0/

{icons}
""" + engine.extra_notices()


def prepare(root):
    config = root / ".dart_tool"
    graph = json.loads((config / "package_graph.json").read_text())
    packages = json.loads((config / "package_config.json").read_text())["packages"]
    paths = {p["name"]: config / unquote(urlparse(p["rootUri"]).path) for p in packages}
    output = root / "build/web/assets/NOTICES"
    original = output.read_text(encoding="utf-8").partition(MARKER)[0]
    names = check_notices(original, graph, paths)
    fonts = paths["flutter"].parents[1] / "bin/cache/artifacts/material_fonts"
    engine.check(paths["flutter"].parents[1])
    output.write_text(supplement(original, fonts), encoding="utf-8")
    print(f"Notices for {len(names)} dependencies and the project verified, two fonts credited.")


if __name__ == "__main__":
    prepare(Path.cwd())
