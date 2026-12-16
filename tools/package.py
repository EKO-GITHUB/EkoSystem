"""Verify manifests and translations, then build local, reproducible dual-client zip files."""
import argparse
from pathlib import Path
import re
from zipfile import ZipFile, ZipInfo, ZIP_STORED

ROOT = Path(__file__).resolve().parents[1]
ACTIVE = ("EkoUI", "EkoBags")
DORMANT = ("EkoFrames", "EkoPlates", "EkoBars", "EkoAuras", "EkoCooldowns", "EkoChat", "EkoTools")
LANGUAGES = "enUS deDE esES esMX frFR itIT koKR ptBR ptPT ruRU zhCN zhTW".split()


def require(condition, message):
    if not condition:
        raise ValueError(message)


def translations(module):
    directory = ROOT / module / "Locales"
    require({p.stem for p in directory.glob("*.lua")} == set(LANGUAGES), f"{module}: locale coverage")
    source = None
    for language in LANGUAGES:
        file = directory / (language + ".lua")
        text = file.read_text(encoding="utf-8")
        if language != "enUS":
            require(text.startswith(f'if GetLocale() ~= "{language}" then return end'), f"{file}: guard")
        pairs = re.findall(r'^L\.(\w+) = "(.+)"$', text, flags=re.M)
        fields = {k: re.findall(r"%[sd]", value) for k, value in pairs}
        require(fields and len(fields) == len(pairs), f"{file}: duplicate or empty translation")
        if source is None:
            source = fields
        require(source == fields, f"{file}: missing keys or incorrect format placeholders")
    print(f"{module}: {len(source)} keys in {len(LANGUAGES)} tables, enGB uses enUS")


def manifest(module):
    folder = ROOT / module
    toc = folder / (module + ".toc")
    lines = toc.read_text(encoding="utf-8").splitlines()
    meta = dict(line[3:].split(": ", 1) for line in lines if line.startswith("## "))
    require(set(meta["Interface"].split(", ")) == {"120107", "16001"}, f"{module}: interface mismatch")
    require("Notes" in meta and all("Notes-" + code in meta for code in LANGUAGES[1:] + ["enGB"]),
            f"{module}: localized notes")
    if module != "EkoUI":
        require(meta.get("Dependencies") == "EkoUI", f"{module}: core dependency")
    else:
        require("Dependencies" not in meta, "EkoUI must work alone")
    files = [folder / line.replace("\\", "/") for line in lines if line and not line.startswith("#")]
    require(len(files) == len(set(files)) and set(files) == set(folder.rglob("*.lua")),
            f"{module}: missing, unlisted or repeated Lua source")
    if module in DORMANT:
        require(not files and meta["DefaultState"] == "disabled", f"{module}: dormant module has code")
    else:
        require(files[0].name == "enUS.lua", f"{module}: fallback locale must load first")
        translations(module)
    return meta["Version"], [toc] + files


def write_package(name, version, files):
    destination = ROOT / "dist" / f"{name}-{version}.zip"
    destination.parent.mkdir(exist_ok=True)
    with ZipFile(destination, "w") as archive:
        for path in files:
            entry = ZipInfo(path.relative_to(ROOT).as_posix())
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            # Keep tiny Lua packages byte-identical across zlib and zlib-ng builds.
            archive.writestr(entry, path.read_bytes().replace(b"\r\n", b"\n"), compress_type=ZIP_STORED)
    with ZipFile(destination) as archive:
        require(archive.testzip() is None, f"{destination}: CRC error")
        require(archive.namelist() == [p.relative_to(ROOT).as_posix() for p in files], "Archive contents differ")
    print(f"{destination.name}: verified {len(files)} files")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Validate without building")
    args = parser.parse_args()
    packages = {name: manifest(name) for name in ACTIVE + DORMANT}
    version = packages["EkoUI"][0]
    require(all(v == version for v, _ in packages.values()), "Different module versions")
    if not args.check:
        bundle = []
        for name in ACTIVE:
            files = packages[name][1]
            write_package(name, version, files)
            bundle.extend(files)
        write_package("EkoSystem", version, bundle)


if __name__ == "__main__":
    main()
