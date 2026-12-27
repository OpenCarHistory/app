"""Synthetic cases for the notices included in the build."""
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory

from notices import MARKER, SEPARATOR, check_notices, runtime_packages, supplement, verify_packages


class NoticeTests(unittest.TestCase):
    def test_runtime(self):
        graph = {"roots": ["app"], "packages": [
            {"name": "app", "dependencies": ["lib"], "devDependencies": ["test"]},
            {"name": "lib", "dependencies": ["transitive"]},
            {"name": "transitive", "dependencies": []},
        ]}
        self.assertEqual(runtime_packages(graph), {"lib", "transitive"})

    def test_engine(self):
        with TemporaryDirectory() as folder:
            root = Path(folder)
            paths = {"sky_engine": root}
            (root / "LICENSE").write_text("moteur\n\ntexte A" + SEPARATOR + "tiers\n\ntexte B")
            verify_packages("moteur\nautre\n\ntexte A\ntiers\n\ntexte B", paths, paths)
            with self.assertRaises(ValueError):
                verify_packages("texte A", paths, paths)

    def test_project(self):
        with TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "LICENSE").write_text("Licence du projet")
            graph = {"roots": ["app"], "packages": [{"name": "app", "dependencies": []}]}
            check_notices("app\n\nLicence du projet", graph, {"app": root})
            with self.assertRaises(ValueError):
                check_notices("Mentions des composants", graph, {"app": root})

    def test_fonts(self):
        with TemporaryDirectory() as folder:
            fonts = Path(folder)
            icons = fonts / "MaterialIcons_LICENSE.txt"
            icons.write_text("Attribution 4.0 International\nExemple")
            (fonts / "Roboto_LICENSE.txt").write_text("Apache License\nExemple")
            original = "Mentions du moteur\nApache License\nExemple"
            result = supplement(original, fonts)
            self.assertEqual(supplement(result, fonts), result)
            self.assertTrue(result.startswith(original + MARKER))
            self.assertIn(icons.read_text(), result)
            self.assertIn("Roboto Regular", result)
            with self.assertRaises(ValueError):
                supplement("Mention manquante", fonts)
            icons.write_text("Licence modifiée")
            with self.assertRaises(ValueError):
                supplement(original, fonts)


if __name__ == "__main__":
    unittest.main()
