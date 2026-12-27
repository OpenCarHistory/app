"""Check how setup.sh installs the SDK, with a tiny archive and a local server."""
import hashlib
import io
import os
import re
import socket
import struct
import subprocess
import tarfile
import tempfile
import threading
import unittest
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

SETUP = Path(__file__).with_name("setup.sh")
STUB = b"#!/bin/sh\nexit 0\n"


def sdk_archive():
    """Return an SDK archive whose files belong to user 1000, like Flutter's."""
    buffer = io.BytesIO()
    with tarfile.open(fileobj=buffer, mode="w:xz") as archive:
        for name in ("flutter/bin/flutter", "flutter/bin/cache/dart-sdk/bin/dart"):
            info = tarfile.TarInfo(name)
            info.size, info.mode, info.uid, info.gid = len(STUB), 0o755, 1000, 1000
            archive.addfile(info, io.BytesIO(STUB))
    return buffer.getvalue()


class SetupTests(unittest.TestCase):
    def install(self, checksum=None, resets=0):
        archive = sdk_archive()
        requests = []

        class Handler(BaseHTTPRequestHandler):
            def do_GET(self):
                requests.append(self.path)
                self.send_response(200)
                self.send_header("Content-Length", str(len(archive)))
                self.end_headers()
                if len(requests) > resets:
                    self.wfile.write(archive)
                    return
                self.wfile.write(archive[: len(archive) // 2])
                # Closing with a zero linger time sends a connection reset.
                self.connection.setsockopt(
                    socket.SOL_SOCKET, socket.SO_LINGER, struct.pack("ii", 1, 0)
                )
                self.connection.close()

            def log_message(self, *args):
                pass

        server = ThreadingHTTPServer(("127.0.0.1", 0), Handler)
        server.handle_error = lambda *args: None
        threading.Thread(target=server.serve_forever, daemon=True).start()
        self.addCleanup(server.server_close)
        self.addCleanup(server.shutdown)

        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        tools = Path(folder.name) / "app/tools"
        tools.mkdir(parents=True)
        (tools / "catalog.py").write_text("", encoding="utf-8")
        script, urls = re.subn(
            r"https://storage\.googleapis\.com",
            f"http://127.0.0.1:{server.server_port}",
            SETUP.read_text(encoding="utf-8"),
        )
        script, sums = re.subn(
            r"\b[0-9a-f]{64}\b",
            checksum or hashlib.sha256(archive).hexdigest(),
            script,
        )
        self.assertEqual((urls, sums), (1, 1))
        (tools / "setup.sh").write_text(script, encoding="utf-8")

        cache = Path(folder.name) / "cache"
        env = {
            key: value
            for key, value in os.environ.items()
            if not key.lower().endswith("_proxy") and key != "TAR_OPTIONS"
        }
        env.update(XDG_CACHE_HOME=str(cache), HOME=folder.name)
        result = subprocess.run(
            ["bash", str(tools / "setup.sh")],
            env=env,
            capture_output=True,
            text=True,
            timeout=60,
        )
        version = re.search(r"^version=(.+)$", script, re.MULTILINE)[1]
        root = cache / "opencarhistory" / version
        self.assertEqual(list(root.glob("download.*")), [], "leftover download")
        return result, root / "flutter", len(requests)

    def test_sdk_belongs_to_current_user(self):
        # Only root can give files away, so this only fails when run as root.
        result, sdk, _ = self.install()
        self.assertEqual(result.returncode, 0, result.stderr)
        for path in (sdk, *sdk.rglob("*")):
            info = path.stat()
            self.assertEqual((info.st_uid, info.st_gid), (os.getuid(), os.getgid()))

    def test_interrupted_download_is_retried(self):
        result, sdk, requests = self.install(resets=1)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(requests, 2)
        self.assertTrue((sdk / "bin/flutter").is_file())

    def test_wrong_checksum_is_refused(self):
        result, sdk, _ = self.install(checksum="0" * 64)
        self.assertNotEqual(result.returncode, 0)
        self.assertFalse(sdk.exists())


if __name__ == "__main__":
    unittest.main()
