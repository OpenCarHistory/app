"""Check what publish.sh puts in a new repository, without reaching GitHub."""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).parents[1]
LIST = "tools/published_files.txt"
# Tracked files that a new repository does not need.
EXCLUDED = set()
# Answers like the GitHub CLI, for an account that has no repository yet.
GH = """#!/bin/sh
case "$*" in
  "api user --jq .login") echo fictional ;;
  "api user --jq .id") echo 1 ;;
  "api repos/"*) exit 1 ;;
  "repo create "*|"api --method POST repos/"*) echo "$*" >> "$GH_LOG" ;;
  *) echo "Unexpected call: gh $*" >&2; exit 2 ;;
esac
"""


def published():
    return (ROOT / LIST).read_text(encoding="utf-8").splitlines()


def git(*arguments, folder=ROOT, **options):
    result = subprocess.run(
        ["git", *arguments], cwd=folder, check=True, capture_output=True, **options)
    return result.stdout.decode().split("\0")[:-1]


class PublishTests(unittest.TestCase):
    maxDiff = None

    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        self.source = self.root / "source"
        for name in published():
            target = self.source / name
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ROOT / name, target)
        (self.root / "bin").mkdir()
        gh = self.root / "bin/gh"
        gh.write_text(GH, encoding="utf-8")
        gh.chmod(0o755)
        self.log = self.root / "gh.log"
        self.remote = self.root / "remote.git"
        git("init", "-q", "--bare", "-b", "main", str(self.remote), folder=self.root)

    def publish(self):
        # Git sends the push to a local folder instead of GitHub.
        environment = os.environ | {
            "PATH": f"{self.root / 'bin'}:{os.environ['PATH']}",
            "GH_LOG": str(self.log),
            "GIT_CONFIG_GLOBAL": os.devnull,
            "GIT_CONFIG_NOSYSTEM": "1",
            "GIT_CONFIG_COUNT": "1",
            "GIT_CONFIG_KEY_0": f"url.{self.remote}.insteadOf",
            "GIT_CONFIG_VALUE_0": "https://github.com/fictional/cars.git",
        }
        return subprocess.run(
            ["bash", "tools/publish.sh", "fictional", "cars"], cwd=self.source,
            env=environment, capture_output=True, text=True, timeout=60)

    @unittest.skipUnless((ROOT / ".git").exists(), "a source archive has no tracked files")
    def test_every_tracked_file_is_published_or_excluded(self):
        tracked = set(git("ls-files", "-z"))
        listed = published()
        self.assertEqual(len(listed), len(set(listed)), f"{LIST} names a file twice")
        self.assertEqual(
            sorted(tracked - EXCLUDED - set(listed)), [],
            f"add these files to {LIST}, or to EXCLUDED in tools/test_publish.py")
        self.assertEqual(
            sorted(set(listed) - tracked), [], f"{LIST} names files that are not tracked")
        self.assertEqual(sorted(EXCLUDED & set(listed)), [], "published and excluded")
        self.assertEqual(sorted(EXCLUDED - tracked), [], "excluded but not tracked")

    def test_only_the_listed_files_are_published(self):
        for name in ("private.pdf", "docs/private.md", "lib/private.dart"):
            (self.source / name).write_text("fictional private document", encoding="utf-8")
        result = self.publish()
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertCountEqual(
            git("ls-tree", "-r", "-z", "--name-only", "main", folder=self.remote), published())
        self.assertIn("repo create fictional/cars --public", self.log.read_text())

    def test_nothing_is_created_when_a_file_is_missing_or_a_link(self):
        for replace in (False, True):
            with self.subTest(link=replace):
                path = self.source / "docs/SETUP.md"
                path.unlink(missing_ok=True)
                if replace:
                    path.symlink_to(ROOT / "docs/SETUP.md")
                result = self.publish()
                self.assertEqual(result.returncode, 1)
                self.assertIn("Missing file or symbolic link: docs/SETUP.md", result.stderr)
                self.assertFalse((self.source / ".git").exists())
                self.assertFalse(self.log.exists())


if __name__ == "__main__":
    unittest.main()
