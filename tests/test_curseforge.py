"""Exercise release detection and changelogs in disposable Git history, offline."""
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))

import curseforge


class CurseForge(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        root = patch.object(curseforge, "ROOT", self.root)
        root.start()
        self.addCleanup(root.stop)
        self.git("init", "-q", "-b", "main")
        self.git("config", "user.name", "Release tests")
        self.git("config", "user.email", "tests@example.invalid")
        self.git("config", "commit.gpgsign", "false")
        self.bump("0.1.0-alpha.9")
        self.before = self.git("rev-parse", "HEAD")

    def git(self, *args):
        return subprocess.check_output(["git", *args], cwd=self.root, encoding="utf-8").strip()

    def commit(self, file, title, contents="test"):
        path = self.root / file
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(contents, encoding="utf-8")
        self.git("add", file)
        self.git("commit", "-qm", title)

    def bump(self, version):
        self.commit("EkoSystem.toc", f"Prepare {version}",
                    f"## Interface: 120107, 16001\n## Version: {version}\n")

    def test_same_version_does_not_publish(self):
        self.commit("EkoBags/Bags.lua", "Change a bag setting")
        self.assertIsNone(curseforge.prepare(self.before))

    def test_multi_commit_push_and_titles_from_earlier_pushes(self):
        self.commit("EkoUI/Locales/deDE.lua", 'Translate "Größe"')
        self.commit("tests/run.lua", "Test only")
        self.commit("EkoFrames/Frames.lua", "Unshipped module")
        before = self.git("rev-parse", "HEAD")
        self.bump("0.1.0-alpha.10")
        self.commit("EkoBags/Media/EkoBags.tga", "Update the bag icon")
        self.commit("README.md", "Update the docs")
        version, metadata = curseforge.prepare(before)
        self.assertEqual(version, "0.1.0-alpha.10")
        self.assertEqual(metadata["displayName"], f"EkoSystem {version}")
        self.assertEqual(metadata["releaseType"], "release")
        self.assertEqual(metadata["gameVersionNames"], ["12.1.7", "1.60.1"])
        self.assertEqual(metadata["changelog"].splitlines(), [
            "- Update the bag icon", "- Prepare 0.1.0-alpha.10", '- Translate "Größe"',
        ])

    def test_version_bumps_across_merges(self):
        self.git("switch", "-qc", "beta")
        self.commit("EkoMerchant/Merchant.lua", "Fix totals")
        self.bump("0.1.0-beta.1")
        self.git("switch", "-q", "main")
        self.git("merge", "-q", "--no-ff", "beta", "-m", "Merge beta")
        _, beta = curseforge.prepare(self.before)
        self.assertEqual(beta["releaseType"], "release")
        self.assertIn("Fix totals", beta["changelog"])
        self.assertNotIn("Merge beta", beta["changelog"])
        before = self.git("rev-parse", "HEAD")
        self.bump("0.1.0")
        _, stable = curseforge.prepare(before)
        self.assertEqual(stable["releaseType"], "release")
        self.assertNotIn("Fix totals", stable["changelog"])

    def test_invalid_or_lower_versions_cannot_become_releases(self):
        for value in ("0.1.0-alpha.8", "0.1.0-rc.1", "0.2", "0.2.0-beta.x"):
            with self.subTest(value=value):
                self.bump(value)
                with self.assertRaises(ValueError):
                    curseforge.prepare(self.before)


if __name__ == "__main__":
    unittest.main()
