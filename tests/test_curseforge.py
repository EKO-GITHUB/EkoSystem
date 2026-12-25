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

    def test_feature_release_after_patch(self):
        self.bump("0.1.25")
        before = self.git("rev-parse", "HEAD")
        self.commit("EkoTools/Flights.lua", "Show flight times and in-flight progress in EkoTools")
        self.bump("0.2.0")
        version, metadata = curseforge.prepare(before)
        self.assertEqual(version, "0.2.0")
        self.assertEqual(metadata["displayName"], "EkoSystem 0.2.0")
        self.assertEqual(metadata["releaseType"], "release")
        self.assertEqual(metadata["changelog"].splitlines()[:6], [
            "EkoSystem 0.2.0",
            "- Prepare 0.2.0",
            "- Show flight times and in-flight progress in EkoTools",
            "",
            "EkoSystem 0.1.25",
            "- Prepare 0.1.25",
        ])

    def test_only_shipped_binding_files_count(self):
        self.commit("Bindings.xml", "Add settings binding")
        self.commit("EkoMerchants/Bindings.xml", "Add review binding")
        self.commit("EkoBags/Bindings.xml", "Unused bag bindings")
        self.commit("EkoMerchants/Example.xml", "Unused XML")
        self.bump("0.1.0")
        _, metadata = curseforge.prepare(self.before)
        self.assertIn("Add settings binding", metadata["changelog"])
        self.assertIn("Add review binding", metadata["changelog"])
        self.assertNotIn("Unused", metadata["changelog"])

    def test_commits_under_the_retired_merchant_folder_count(self):
        self.commit("EkoMerchant/Merchant.lua", "Fix totals")
        self.commit("EkoMerchant/Bindings.xml", "Add review binding")
        self.commit("EkoMerchant/Example.xml", "Unused XML")
        self.bump("0.43.1")
        before = self.git("rev-parse", "HEAD")
        self.git("mv", "EkoMerchant", "EkoMerchants")
        self.git("commit", "-qm", "Rename EkoMerchant to EkoMerchants")
        self.bump("0.44.0")
        _, metadata = curseforge.prepare(before)
        self.assertEqual(metadata["changelog"].splitlines()[:8], [
            "EkoSystem 0.44.0",
            "- Prepare 0.44.0", "- Rename EkoMerchant to EkoMerchants",
            "",
            "EkoSystem 0.43.1",
            "- Prepare 0.43.1", "- Add review binding", "- Fix totals",
        ])

    def test_multi_commit_push_and_titles_from_earlier_pushes(self):
        self.commit("EkoTools/Flights.lua", "Show flight times")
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
        self.assertEqual(metadata["changelogType"], "text")
        self.assertEqual(metadata["changelog"].splitlines(), [
            "EkoSystem 0.1.0-alpha.10",
            "- Update the bag icon", "- Prepare 0.1.0-alpha.10", '- Translate "Größe"', "- Show flight times",
            "",
            "EkoSystem 0.1.0-alpha.9",
            "- Prepare 0.1.0-alpha.9",
        ])

    def test_version_bumps_across_merges(self):
        self.git("switch", "-qc", "beta")
        self.commit("EkoMerchants/Merchant.lua", "Fix totals")
        self.bump("0.1.0-beta.1")
        self.git("switch", "-q", "main")
        self.git("merge", "-q", "--no-ff", "beta", "-m", "Merge beta")
        _, beta = curseforge.prepare(self.before)
        self.assertEqual(beta["releaseType"], "release")
        self.assertEqual(beta["changelog"].splitlines(), [
            "EkoSystem 0.1.0-beta.1",
            "- Prepare 0.1.0-beta.1", "- Fix totals",
            "",
            "EkoSystem 0.1.0-alpha.9",
            "- Prepare 0.1.0-alpha.9",
        ])
        self.commit("EkoUI/Core.lua", "Update the launcher")
        before = self.git("rev-parse", "HEAD")
        self.bump("0.1.0")
        self.commit("EkoBags/EkoBags.toc", "Update bag metadata")
        version, stable = curseforge.prepare(before)
        self.assertEqual(version, "0.1.0")
        self.assertEqual(stable["releaseType"], "release")
        self.assertEqual(stable["changelog"].splitlines(), [
            "EkoSystem 0.1.0",
            "- Update bag metadata", "- Prepare 0.1.0", "- Update the launcher",
            "",
            *beta["changelog"].splitlines(),
        ])
        # Pushing both versions together still submits only the final ZIP.
        self.assertEqual(curseforge.prepare(self.before), (version, stable))

    def test_merge_keeps_each_commit_even_when_the_files_match(self):
        self.git("switch", "-qc", "feature")
        self.commit("EkoUI/Core.lua", "Update the launcher")
        self.git("switch", "-q", "main")
        self.commit("README.md", "Document the launcher")
        self.commit("EkoUI/Core.lua", "Update the launcher")
        self.git("merge", "-q", "--no-ff", "feature", "-m", "Merge feature")
        self.bump("0.1.0")
        _, metadata = curseforge.prepare(self.before)
        self.assertEqual(metadata["changelog"].splitlines(), [
            "EkoSystem 0.1.0",
            "- Prepare 0.1.0", "- Update the launcher", "- Update the launcher",
            "",
            "EkoSystem 0.1.0-alpha.9",
            "- Prepare 0.1.0-alpha.9",
        ])

    def test_original_manifest_and_intermediate_versions(self):
        self.git("switch", "--orphan", "legacy", "-q")
        self.commit("EkoUI/EkoUI.toc", "Introduce EkoUI", "## Version: 0.1.0-alpha.1\n")
        before = self.git("rev-parse", "HEAD")
        self.git("rm", "-q", "EkoUI/EkoUI.toc")
        self.bump("0.1.0-alpha.2")
        self.commit("EkoUI/Core.lua", "Improve settings")
        self.bump("0.1.0-alpha.3")
        self.commit("EkoUI/Core.lua", "Improve settings", "more")
        self.bump("0.1.0-alpha.4")
        version, metadata = curseforge.prepare(before)
        self.assertEqual(version, "0.1.0-alpha.4")
        self.assertEqual(metadata["changelog"].splitlines(), [
            "EkoSystem 0.1.0-alpha.4",
            "- Prepare 0.1.0-alpha.4", "- Improve settings",
            "",
            "EkoSystem 0.1.0-alpha.3",
            "- Prepare 0.1.0-alpha.3", "- Improve settings",
            "",
            "EkoSystem 0.1.0-alpha.2",
            "- Prepare 0.1.0-alpha.2",
            "",
            "EkoSystem 0.1.0-alpha.1",
            "- Introduce EkoUI",
        ])

    def test_shallow_history_cannot_produce_a_partial_changelog(self):
        self.bump("0.1.0")
        before = self.git("rev-parse", "HEAD")
        self.bump("0.1.1")
        self.git("clone", "-q", "--depth=2", "--no-local", ".", "shallow")
        with patch.object(curseforge, "ROOT", self.root / "shallow"):
            with self.assertRaisesRegex(ValueError, "full history"):
                curseforge.prepare(before)

    def test_invalid_or_lower_versions_cannot_become_releases(self):
        for value in ("0.1.0-alpha.8", "0.1.0-rc.1", "0.2", "0.2.0-beta.x"):
            with self.subTest(value=value):
                self.bump(value)
                with self.assertRaises(ValueError):
                    curseforge.prepare(self.before)


if __name__ == "__main__":
    unittest.main()
