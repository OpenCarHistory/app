"""Contrôles négatifs du dispositif de recette, sans serveur ni navigateur."""
import hashlib
from types import SimpleNamespace
import unittest
from unittest.mock import Mock

from dossier_audit import Audit, AuditFailure, PUBLIC, ROOT


class AuditTest(unittest.TestCase):
    def setUp(self):
        self.audit = Audit(SimpleNamespace(server_port=3000), ["fictif-xyz"])
        self.audit.session = Mock()
        self.audit.session.send.return_value = {}
        self.page = Mock()
        self.page.context.cookies.return_value = []

    def test_resource(self):
        self.audit.request("/app/index.html", {})
        self.assertFalse(self.audit.errors)
        self.audit.loading = False
        self.audit.request("/app/index.html", {})
        self.assertIn("requête inattendue", self.audit.errors)

    def test_history(self):
        self.audit.session.send.return_value = {"entries": [{"url": "/app/#FICTIF%20xyz"}]}
        self.page.evaluate.side_effect = [[], False]
        with self.assertRaisesRegex(AuditFailure, "^historique$"):
            self.audit.check(self.page)

    def test_storage(self):
        self.page.evaluate.side_effect = [[], True]
        with self.assertRaisesRegex(AuditFailure, "^stockage$"):
            self.audit.check(self.page)

    def test_cache(self):
        # Même liste de chemins et même taille de cache, une seule réponse différente.
        home = self.audit.home
        version = (ROOT / "och-worker.js").read_text().split('"')[1]
        resources = [[home + key, hashlib.sha256((ROOT / key).read_bytes()).hexdigest(), [], []]
                     for key in PUBLIC]
        resources[0][1] = hashlib.sha256(b"fictif").hexdigest()
        self.page.evaluate.return_value = [["och-public:" + home + ":" + version],
                                           resources, [home + "och-worker.js"]]
        with self.assertRaisesRegex(AuditFailure, "^cache modifié$"):
            self.audit.public_cache(self.page)


if __name__ == "__main__":
    unittest.main()
