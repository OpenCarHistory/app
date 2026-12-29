"""Test of the private archive with an entirely fictional miniature build."""
from io import BytesIO
import os
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import call, patch
from zipfile import ZipFile

from candidate import archive, save
from catalog import EDITIONS
from notices import MARKER
from offline import PUBLIC, generate


class CandidateTests(unittest.TestCase):
    def setUp(self):
        folder = TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        for name in PUBLIC:
            path = self.root / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(b"fictif")
        (self.root / "index.html").write_bytes(b'<base href="/app/">')
        (self.root / "assets/NOTICES").write_text(MARKER, encoding="utf-8")
        generate(self.root)
        # The real catalogues are not loaded for unit tests.
        data = patch("candidate.check_snapshot")
        self.check = data.start()
        self.addCleanup(data.stop)
        recalls = patch("candidate.check_recalls")
        self.recalls = recalls.start()
        self.addCleanup(recalls.stop)

    def build(self):
        return archive(self.root, b"Guide fictif")

    def test_content(self):
        (self.root / "brouillon.txt").write_bytes(b"hors perimetre")
        result = self.build()
        self.assertEqual(self.check.mock_calls, [call(e, b"fictif") for e in EDITIONS])
        self.recalls.assert_called_once_with(b"fictif")
        with ZipFile(BytesIO(result)) as bundle:
            self.assertEqual(bundle.namelist(),
                             ["ESSAIS.md"] + ["app/" + n for n in (*PUBLIC, "och-worker.js")])
            for name in (*PUBLIC, "och-worker.js"):
                self.assertEqual(bundle.read("app/" + name), (self.root / name).read_bytes())
            self.assertIn(b"Guide fictif", bundle.read("ESSAIS.md"))
        os.utime(self.root / "index.html", (1, 1))
        self.assertEqual(result, self.build())

    def test_mismatch(self):
        for name in ("print.js", "och-worker.js"):
            path = self.root / name
            before = path.read_bytes()
            path.write_bytes(before + b" modification")
            with self.assertRaises(ValueError):
                self.build()
            self.assertEqual(path.read_bytes(), before + b" modification")
            path.write_bytes(before)

    def test_incomplete(self):
        for name in ("index.html", "assets/NOTICES"):
            path = self.root / name
            before = path.read_bytes()
            path.write_bytes(b"autre")
            generate(self.root)
            with self.assertRaises(ValueError):
                self.build()
            path.write_bytes(before)
        self.check.side_effect = ValueError("catalogue")
        generate(self.root)
        with self.assertRaisesRegex(ValueError, "catalogue"):
            self.build()

    def test_invalid_recalls(self):
        self.recalls.side_effect = ValueError("recalls")
        with self.assertRaisesRegex(ValueError, "recalls"):
            self.build()

    def test_links_and_missing_files(self):
        path = self.root / "main.dart.js"
        moved = path.rename(self.root / "copie")
        with self.assertRaises(ValueError):
            self.build()
        path.symlink_to(moved)
        with self.assertRaises(ValueError):
            self.build()

    def test_worker_link(self):
        path = self.root / "och-worker.js"
        destination = self.root / "autre"
        destination.write_bytes(b"ne pas remplacer")
        path.unlink()
        path.symlink_to(destination)
        with self.assertRaises(ValueError):
            generate(self.root)
        with self.assertRaises(ValueError):
            self.build()
        self.assertEqual(destination.read_bytes(), b"ne pas remplacer")

    def test_preserve(self):
        output = save(self.root, b"archive")
        self.assertEqual(save(self.root, b"archive"), output)
        output.write_bytes(b"existant")
        with self.assertRaises(FileExistsError):
            save(self.root, b"archive")
        self.assertEqual(output.read_bytes(), b"existant")


if __name__ == "__main__":
    unittest.main()
