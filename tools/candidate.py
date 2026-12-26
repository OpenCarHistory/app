"""Prépare une archive privée à partir du build vérifié pour /app/."""
from hashlib import sha256
from io import BytesIO
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from catalog import check_snapshot
from notices import MARKER
from offline import PUBLIC, read_resource, render_worker


def archive(web, guide):
    # Empaqueter exactement les octets contrôlés, y compris le worker existant.
    files = {name: read_resource(web, name) for name in (*PUBLIC, "och-worker.js")}
    if b'<base href="/app/">' not in files["index.html"]:
        raise ValueError("Reconstruire pour le chemin /app/")
    check_snapshot(files["assets/assets/ademe.json"])
    if MARKER.encode() not in files["assets/NOTICES"]:
        raise ValueError("Mentions des polices absentes")
    version, worker = render_worker(files.__getitem__)
    if files["och-worker.js"] != worker:
        raise ValueError("Copie hors ligne incohérente avec les ressources du build")

    buffer = BytesIO()
    with ZipFile(buffer, "w") as bundle:
        def add(name, data):
            # Date ZIP fixe. Ne reprendre ni chemins locaux ni métadonnées du poste.
            entry = ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            bundle.writestr(entry, data, compress_type=ZIP_DEFLATED)

        add("ESSAIS.md", guide + f"\nVersion du cache public · `{version}`\n".encode())
        for name, data in files.items():
            add("app/" + name, data)
    return buffer.getvalue()


def save(folder, content):
    digest = sha256(content).hexdigest()
    path = folder / f"OpenCarHistory-essai-{digest[:12]}.zip"
    if not path.is_symlink() and path.is_file() and path.read_bytes() == content:
        return path
    with path.open("xb") as output:
        output.write(content)
    return path


if __name__ == "__main__":
    root = Path(__file__).resolve().parents[1]
    build = root / "build"
    guide = read_resource(root, "docs/ESSAIS.md")
    content = archive(build / "web", guide)
    print("Archive privée", save(build, content).name)
    print("SHA-256", sha256(content).hexdigest())
