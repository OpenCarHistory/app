"""Negative checks of the acceptance tooling, without a server or browser."""
import hashlib
from types import SimpleNamespace
import unittest
from unittest.mock import Mock

from dossier_audit import Audit, AuditFailure, PUBLIC, ROOT, SAVED


class AuditTest(unittest.TestCase):
    def setUp(self):
        self.audit = Audit(SimpleNamespace(server_port=3000), ["fictif-xyz"], ["ZZZ-TEST"])
        self.audit.session = Mock()
        self.audit.session.send.return_value = {}
        self.page = Mock()
        self.page.context.cookies.return_value = []

    def test_resource(self):
        self.audit.request("/app/index.html", {})
        self.assertFalse(self.audit.errors)
        self.audit.loading = False
        self.audit.request("/app/index.html", {})
        self.assertIn("unexpected request", self.audit.errors)

    def test_browser_update(self):
        # Only the browser can send this destination. A page script cannot forge it.
        script, browser = "/app/och-worker.js", {"Sec-Fetch-Dest": "serviceworker"}
        cases = (
            ("not prepared", False, script, browser, {"unexpected request"}),
            ("prepared", True, script, browser, set()),
            ("page script", True, script, {"Sec-Fetch-Dest": "empty"}, {"unexpected request"}),
            ("other path", True, "/app/index.html", browser, {"unexpected request"}),
            ("parameter", True, script + "?a=b", browser, {"unexpected request"}),
            ("marker", True, script, {**browser, "Referer": "FICTIF%20xyz"}, {"request"}),
        )
        self.audit.loading = False
        for name, prepared, path, headers, errors in cases:
            with self.subTest(name):
                self.audit.errors.clear()
                self.audit.prepared = prepared
                self.audit.request(path, headers)
                self.assertEqual(self.audit.errors, errors)

    def test_history(self):
        self.audit.session.send.return_value = {"entries": [{"url": "/app/#FICTIF%20xyz"}]}
        self.page.evaluate.side_effect = [[], False]
        with self.assertRaisesRegex(AuditFailure, "^history$"):
            self.audit.check(self.page)

    def test_storage(self):
        self.page.evaluate.side_effect = [[], True]
        with self.assertRaisesRegex(AuditFailure, "^storage$"):
            self.audit.check(self.page)

    def test_write(self):
        cases = (
            ("files", True, SAVED, '{"model":"fictif-xyz"}', set()),
            ("identifier", True, SAVED, '{"model":"zzz test"}', {"saved text"}),
            ("other key", True, "other", "", {"Web write"}),
            ("session storage", False, SAVED, "", {"Web write"}),
        )
        for name, local, key, value, errors in cases:
            with self.subTest(name):
                self.audit.errors.clear()
                self.audit.written({"storageId": {"isLocalStorage": local},
                                    "key": key, "newValue": value})
                self.assertEqual(self.audit.errors, errors)

    def test_cache(self):
        # Same list of paths and same cache size, with a single different response.
        home = self.audit.home
        version = (ROOT / "och-worker.js").read_text().split('"')[1]
        resources = [[home + key, hashlib.sha256((ROOT / key).read_bytes()).hexdigest(), [], []]
                     for key in PUBLIC]
        resources[0][1] = hashlib.sha256(b"fictif").hexdigest()
        self.page.evaluate.return_value = [["och-public:" + home + ":" + version],
                                           resources, [home + "och-worker.js"]]
        with self.assertRaisesRegex(AuditFailure, "^modified cache$"):
            self.audit.public_cache(self.page)


if __name__ == "__main__":
    unittest.main()
