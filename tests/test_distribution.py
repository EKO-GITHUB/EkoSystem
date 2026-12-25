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

    def test_tools_and_maps_are_standalone_children(self):
        names = {path.name for path in self.addons.iterdir()}
        self.assertEqual(names, {"EkoSystem", "EkoBags", "EkoMerchants", "EkoTools", "EkoMaps", "EkoSocial", "EkoMinimaps"})
        social = self.addons / "EkoSocial"
        self.assertEqual(check_client.metadata(social / "EkoSocial.toc", "Dependencies"), "EkoSystem")
        self.assertTrue((social / "Media" / "EkoSocial.tga").is_file())
        minimaps = self.addons / "EkoMinimaps"
        self.assertEqual(check_client.metadata(minimaps / "EkoMinimaps.toc", "Dependencies"), "EkoSystem")
        self.assertTrue((minimaps / "Media" / "EkoMinimaps.tga").is_file())
        self.assertEqual(check_client.metadata(self.addons / "EkoMaps" / "EkoMaps.toc", "Dependencies"), "EkoSystem")
        self.assertTrue((self.addons / "EkoMaps" / "Media" / "EkoMaps.tga").is_file())
        tools = self.addons / "EkoTools"
        self.assertEqual(check_client.metadata(tools / "EkoTools.toc", "Dependencies"), "EkoSystem")
        (tools / "Media" / "EkoTools.tga").unlink()
        self.assertEqual(self.verify(), 1)

    def test_auto_loaded_bindings(self):
        paths = {p.relative_to(self.addons).as_posix() for p in self.addons.rglob("*.xml")}
        self.assertEqual(paths, {"EkoSystem/Bindings.xml", "EkoMerchants/Bindings.xml", "EkoSocial/Bindings.xml"})
        for path in paths:
            target = self.addons / path
            data = target.read_bytes()
            self.assertNotIn(b"Bindings.xml", target.with_name(target.parent.name + ".toc").read_bytes())
            target.unlink()
            self.assertEqual(self.verify(), 1)
            for change in (b'default="J"', b'category="BINDING_HEADER_OTHER"', b'runOnUp="true"'):
                target.write_bytes(data.replace(b'category="BINDING_HEADER_EKOSYSTEM"', change, 1))
                self.assertEqual(self.verify(), 1)
                with self.assertRaisesRegex(ValueError, "unassigned EkoSystem binding"):
                    package.validate_bindings(target)
            target.write_bytes(data)
            self.assertEqual(self.verify(), 0)

    def test_texture_and_legacy_install(self):
        icon = self.addons / "EkoSystem" / "EkoUI" / "Media" / "EkoMerchants.tga"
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

    def test_leftover_merchant_folder(self):
        old = self.addons / "EkoMerchant"
        old.mkdir()
        # WoW ignores a folder without its TOC.
        self.assertEqual(self.verify(), 0)
        (old / "EkoMerchant.toc").touch()
        self.assertEqual(self.verify(), 1)
        self.assertEqual(self.verify(strict=False), 0)
        output = io.StringIO()
        with redirect_stdout(output):
            check_client.check(self.client, True)
        self.assertIn("Leftover EkoMerchant detected", output.getvalue())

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
