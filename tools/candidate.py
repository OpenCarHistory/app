"""Prepare a private archive from the verified build for /app/."""
from hashlib import sha256
from io import BytesIO
from pathlib import Path
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

from catalog import EDITIONS, check_snapshot
from notices import MARKER
from offline import PUBLIC, read_resource, render_worker
from recalls import parse as check_recalls


def archive(web, guide):
    # Package exactly the bytes checked, including the existing worker.
    files = {name: read_resource(web, name) for name in (*PUBLIC, "och-worker.js")}
    if b'<base href="/app/">' not in files["index.html"]:
        raise ValueError("Rebuild for the /app/ path")
    for edition in EDITIONS:
        check_snapshot(edition, files["assets/assets/" + edition.out.name])
    check_recalls(files["assets/assets/recalls.json"])
    if MARKER.encode() not in files["assets/NOTICES"]:
        raise ValueError("Font notices missing")
    version, worker = render_worker(files.__getitem__)
    if files["och-worker.js"] != worker:
        raise ValueError("Offline copy does not match the build resources")

    buffer = BytesIO()
    with ZipFile(buffer, "w") as bundle:
        def add(name, data):
            # Fixed ZIP date. Include neither local paths nor machine metadata.
            entry = ZipInfo(name)
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            bundle.writestr(entry, data, compress_type=ZIP_DEFLATED)

        add("ESSAIS.md", guide + f"\nPublic cache version · `{version}`\n".encode())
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
    print("Private archive", save(build, content).name)
    print("SHA-256", sha256(content).hexdigest())
