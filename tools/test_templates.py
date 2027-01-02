"""Check what the contribution files and GitHub templates ask for."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).parents[1]
FORMS = sorted((ROOT / ".github/ISSUE_TEMPLATE").glob("[0-9]-*.yml"))
REPORT = "https://github.com/OpenCarHistory/app/security/advisories/new"


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


def fields(form):
    """Return the text of each form field by its id."""
    items = re.split(r"^  - type: ", form, flags=re.MULTILINE)[1:]
    found = {}
    for item in items:
        match = re.search(r"^    id: (\w+)$", item, re.MULTILINE)
        if match:
            found[match[1]] = item
    return found


class TemplateTests(unittest.TestCase):
    def test_forms_refuse_personal_data(self):
        self.assertEqual(
            [form.name for form in FORMS],
            ["1-bug.yml", "2-feature.yml", "3-data-source.yml"],
        )
        for form in FORMS:
            with self.subTest(form.name):
                text = form.read_text(encoding="utf-8")
                self.assertIn("/blob/main/SECURITY.md", text)
                confirmation = fields(text)["synthetic"]
                for word in ("no real VIN", "licence plate", "inspection report"):
                    self.assertIn(word, confirmation)
                self.assertIn("required: true", confirmation)

    def test_blank_issues_are_disabled(self):
        config = read(".github/ISSUE_TEMPLATE/config.yml")
        self.assertIn("blank_issues_enabled: false", config)

    def test_new_issues_are_not_marked_ready(self):
        for form in FORMS:
            labels = re.search(r"^labels: (.+)$", form.read_text(encoding="utf-8"), re.MULTILINE)
            self.assertNotIn('"ready"', labels[1])

    def test_data_source_requires_provenance(self):
        form = fields(read(".github/ISSUE_TEMPLATE/3-data-source.yml"))
        for name in ("scope", "version", "licence", "update"):
            self.assertIn("required: true", form[name], name)

    def test_pull_request_asks_for_issue_checks_and_failures(self):
        template = read(".github/pull_request_template.md")
        for text in ("## Linked issue", "## Checks run", "bash tools/check.sh", "## Failures"):
            self.assertIn(text, template)

    def test_contributors_accept_the_project_licence(self):
        self.assertIn("GNU AFFERO GENERAL PUBLIC LICENSE\nVersion 3", read("LICENSE"))
        self.assertIn("## Licence of your contribution", read("CONTRIBUTING.md"))
        self.assertIn("CONTRIBUTING.md#licence-of-your-contribution", read("README.md"))
        template = ".github/pull_request_template.md"
        for path in ("README.md", "CONTRIBUTING.md", template):
            self.assertIn("`AGPL-3.0-only`", read(path), path)
            self.assertIn("APP_STORE_PERMISSION.md", read(path), path)

    def test_app_store_permission_requires_the_source(self):
        permission = read("APP_STORE_PERMISSION.md")
        for text in ("section 7", "Corresponding Source", "at no charge"):
            self.assertIn(text, permission)
        self.assertIn(" APP_STORE_PERMISSION.md ", read("tools/publish.sh"))

    def test_private_reporting_matches_the_privacy_page(self):
        for path in ("SECURITY.md", "docs/CONFIDENTIALITE.md"):
            text = read(path)
            self.assertIn(f"[GitHub private reporting]({REPORT})", text)
            self.assertIn("only if GitHub", text)

    def test_local_links(self):
        for path in ("CONTRIBUTING.md", "SECURITY.md", "APP_STORE_PERMISSION.md"):
            for target in re.findall(r"\]\((?!https?:)([^)#]+)", read(path)):
                self.assertTrue((ROOT / target).is_file(), f"{path}: {target}")


if __name__ == "__main__":
    unittest.main()
