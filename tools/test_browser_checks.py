"""Check the runner of the browser checks, without a browser."""
from pathlib import Path
import re
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import browser_checks
from browser_checks import TOOLS, launch, reason, scripts

VALUE = "ochfictifvaleur"


class PlaywrightError(Exception):
    """Same shape as a Playwright error, whose message quotes the page."""


def caught(action):
    try:
        action()
    except BaseException as exc:
        return exc


class ReportTest(unittest.TestCase):
    def test_category(self):
        def fail():
            raise RuntimeError("Check failed · storage")
        self.assertRegex(reason(caught(fail)),
                         r"^Check failed · storage · test_browser_checks\.py:\d+ > ")

    def test_value_is_hidden(self):
        def fail():
            raise PlaywrightError(f"unexpected value {VALUE}")
        report = reason(caught(fail))
        self.assertTrue(report.startswith("PlaywrightError · test_browser_checks.py:"))
        self.assertNotIn(VALUE, report)

    def test_position_of_the_original_error(self):
        def original():
            raise PlaywrightError(VALUE)

        def fail():
            try:
                original()
            except Exception:
                raise SystemExit("Release blocked · PlaywrightError") from None
        report = reason(caught(fail))
        line = original.__code__.co_firstlineno + 1
        self.assertTrue(report.endswith(f"test_browser_checks.py:{line}"))
        self.assertNotIn(VALUE, report)


class RunTest(unittest.TestCase):
    def run_script(self, content):
        with TemporaryDirectory() as folder, patch("builtins.print") as output:
            path = Path(folder) / "check_fictif.py"
            path.write_text(content, encoding="utf-8")
            passed = launch(path)
        return passed, "\n".join(str(call.args[0]) for call in output.call_args_list)

    def test_result(self):
        self.assertTrue(self.run_script("print('Verified')")[0])
        for content in (f"import sys; print('{VALUE}', file=sys.stderr); raise ValueError('{VALUE}')",
                        "raise SystemExit('Release blocked · input')", "import absent_module",
                        "import os; os.abort()"):
            with self.subTest(content):
                passed, report = self.run_script(content)
                self.assertFalse(passed)
                self.assertNotIn(VALUE, report)

    def test_time_limit(self):
        with patch.object(browser_checks, "LIMIT", 0.5):
            passed, report = self.run_script("import time; time.sleep(60)")
        self.assertFalse(passed)
        self.assertIn("no result after 0.5 s", report)

    def test_every_script_is_run(self):
        names = [path.name for path in scripts()]
        self.assertEqual(sorted(names), sorted(p.name for p in TOOLS.glob("check_*.py")))
        self.assertEqual(names[0], "check_visit.py")


class PinsTest(unittest.TestCase):
    def test_packages(self):
        text = (TOOLS / "browser-requirements.txt").read_text(encoding="utf-8")
        entries = re.split(r"\n(?=\w)", re.sub(r"(?m)^#.*\n", "", text))
        for entry in entries:
            self.assertRegex(entry, r"^[\w-]+==[\d.]+ \\\n\s+--hash=sha256:[0-9a-f]{64}")
        self.assertLessEqual({"playwright", "pypdf"}, {e.split("==")[0] for e in entries})

    def test_chromium(self):
        text = (TOOLS / "setup_browser.sh").read_text(encoding="utf-8")
        self.assertRegex(text, r"(?m)^version=\d+(\.\d+){3}$")
        self.assertRegex(text, r"(?m)^checksum=[0-9a-f]{64}$")
        self.assertIn("sha256sum -c -", text)


if __name__ == "__main__":
    unittest.main()
