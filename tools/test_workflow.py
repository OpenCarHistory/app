"""Check that every run is verified and that only a manual run on main can publish the site."""
import re
import unittest
from pathlib import Path

WORKFLOW = Path(__file__).parents[1] / ".github/workflows/pages.yml"
MANUAL = "github.event_name == 'workflow_dispatch' && github.ref == 'refs/heads/main'"


class WorkflowTests(unittest.TestCase):
    def setUp(self):
        text = WORKFLOW.read_text(encoding="utf-8")
        self.header, jobs = text.split("\njobs:\n")
        parts = re.split(r"^  ([\w-]+):\n", jobs, flags=re.MULTILINE)
        self.jobs = dict(zip(parts[1::2], parts[2::2]))

    def test_triggers(self):
        triggers = self.header.split("\non:\n")[1].split("\npermissions:")[0]
        self.assertEqual(
            triggers,
            "  pull_request:\n  push:\n    branches: [main]\n  workflow_dispatch:",
        )

    def test_verify_always_runs(self):
        self.assertNotRegex(self.jobs["verify"], r"(?m)^    if:")
        # In this order, so that the browser checks use the build that may be published.
        steps = re.findall(r"(?m)^      - (.+)$", self.jobs["verify"])
        self.assertEqual(steps[1:5], [
            "run: bash tools/setup.sh", "run: bash tools/setup_browser.sh",
            "run: bash tools/check.sh", "run: bash tools/check_browser.sh"])
        self.assertEqual(steps[5:], [f"if: {MANUAL}"])
        self.assertNotIn("continue-on-error", self.jobs["verify"])

    def test_no_report_upload(self):
        # The Pages build is the only upload. No trace, screenshot, video or log.
        uploads = re.findall(r"uses: (\S*upload\S*)@", "".join(self.jobs.values()))
        self.assertEqual(uploads, ["actions/upload-pages-artifact"])

    def test_upload_is_manual(self):
        self.assertIn(
            f"      - if: {MANUAL}\n        uses: actions/upload-pages-artifact@",
            self.jobs["verify"],
        )

    def test_publish_is_manual(self):
        publish = self.jobs["publish"]
        self.assertIn(f"    if: {MANUAL}\n", publish)
        self.assertIn("    needs: verify\n", publish)

    def test_single_upload_and_deployment(self):
        jobs = "".join(self.jobs.values())
        self.assertEqual(jobs.count("actions/upload-pages-artifact@"), 1)
        self.assertEqual(jobs.count("actions/deploy-pages@"), 1)
        self.assertIn("actions/deploy-pages@", self.jobs["publish"])

    def test_minimal_permissions(self):
        self.assertTrue(self.header.endswith("\npermissions:\n  contents: read"))
        for name, job in self.jobs.items():
            if name != "publish":
                self.assertNotIn("permissions:", job)

    def test_pinned_actions(self):
        for action in re.findall(r"uses: (\S+)", "".join(self.jobs.values())):
            self.assertRegex(action, r"@[0-9a-f]{40}$")


if __name__ == "__main__":
    unittest.main()
