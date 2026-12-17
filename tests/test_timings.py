"""Offline checks for the flight time import and the notice shipped with its data."""
from hashlib import sha256
from pathlib import Path
import re
import sys
from tempfile import TemporaryDirectory
import unittest
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools"))
import import_timings


class FlightTimes(unittest.TestCase):
    def test_import_only_supported_numeric_routes(self):
        data = import_timings.routes("""
          global = {
            ["Horde"] = {
              [12] = {
                ["name"] = "Example",
                [18] = 100,
                [23] = unsafe(),
              },
              ["NPC"] = {
                [18] = 72,
              },
            },
            ["FactionslessZones"] = {
              [16] = {
                [19] = 60,
              },
            },
          }
          local global_classic = {
            ["Alliance"] = {
              [12] = {
                [18] = 83,
                [20] = 75,
              },
            },
          }
          local global_tbc = {
            ["Alliance"] = {
              [12] = {
                [20] = 80,
              },
            },
          }
          local global_forever = {
            ["Alliance"] = {
              [12] = {
                [18] = 81,
              },
            },
          }
        """)
        self.assertEqual(data["Retail"], {"Horde": {12: {18: 100}}, "Neutral": {16: {19: 60}}})
        self.assertEqual(data["Forever"], {"Alliance": {12: {18: 81, 20: 75}}})

    def test_unreviewed_input(self):
        with TemporaryDirectory() as directory:
            for name in import_timings.HASHES:
                (Path(directory) / name).write_bytes(b"changed")
                with self.assertRaisesRegex(ValueError, "reviewed revision"):
                    import_timings.source(name, Path(directory))

    def test_shipped_data_and_notice(self):
        manifest = (ROOT / "EkoSystem.toc").read_text(encoding="utf-8")
        version = re.search(r"^## Version: (.+)$", manifest, re.M)[1]
        with ZipFile(ROOT / "dist" / f"EkoSystem-{version}.zip") as archive:
            data = archive.read("EkoTools/Timings.lua")
        self.assertIn(import_timings.REVISION.encode(), data)
        notice = data.split(b"--[[\n", 1)[1].split(b"]]\n", 1)[0]
        self.assertEqual(sha256(notice).hexdigest(), import_timings.HASHES["LICENSE"])
        self.assertEqual(data, import_timings.DESTINATION.read_text(encoding="utf-8").encode())
        self.assertEqual(sha256(data).hexdigest(),
                         "03dd957eded8944f25a66f716a8eda73529d2220e6c9757a73c637cad83204d7")


if __name__ == "__main__":
    unittest.main()
