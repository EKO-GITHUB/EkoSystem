"""Exercise the local install check against a disposable copy of the release."""
from contextlib import redirect_stdout
import io
from pathlib import Path
import sys
import tempfile
import unittest
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))

import check_client
import package


class Distribution(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.client = Path(temp.name) / "_forever_"
        self.addons = self.client / "Interface" / "AddOns"
        self.addons.mkdir(parents=True)
        (self.client / "Wow.exe").touch()
        (self.client / ".flavor.info").write_text("Product Flavor!STRING:0\nwowf\n", encoding="utf-8")
        self.info = self.client.parent / ".build.info"
        self.info.write_text("Version!STRING:0|Product!STRING:0|Active!DEC:1\n"
                             "12.1.7.71423|wow|1\n1.60.1.71427|wowf|1\n", encoding="utf-8")
        release = check_client.metadata(ROOT / "EkoSystem.toc", "Version")
        with ZipFile(ROOT / "dist" / f"EkoSystem-{release}.zip") as archive:
            archive.extractall(self.addons)

    def verify(self, strict=True):
        with redirect_stdout(io.StringIO()):
            return check_client.check(self.client, strict)

    def test_exact_release_and_missing_module(self):
        self.assertEqual(self.verify(), 0)
        (self.addons / "EkoBags" / "EkoBags.toc").unlink()
        self.assertEqual(self.verify(), 1)
        self.assertEqual(self.verify(strict=False), 0)

    def test_texture_and_legacy_install(self):
        icon = self.addons / "EkoSystem" / "EkoUI" / "Media" / "EkoMerchant.tga"
        data = icon.read_bytes()
        icon.write_bytes(data[:-1])
        self.assertEqual(self.verify(), 1)
        with self.assertRaisesRegex(ValueError, "invalid TGA"):
            package.validate_texture(icon)
        icon.write_bytes(data)
        legacy = self.addons / "EkoSystem" / "EkoBags"
        legacy.mkdir()
        (legacy / "Init.lua").touch()
        self.assertEqual(self.verify(), 1)

    def test_build_change(self):
        self.info.write_text(self.info.read_text().replace("1.60.1", "1.60.2"), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "16002"):
            self.verify()

    def test_style_violation(self):
        path = self.addons / "Example.lua"
        for code in ('texture:SetTexture("raw")', 'CreateFrame("Button")', 'local f = "GameFontHighlight"'):
            path.write_text(code, encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "EkoUI widgets"):
                package.validate_style(path)


if __name__ == "__main__":
    unittest.main()
