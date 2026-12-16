"""Validate EkoSystem and build a single reproducible addon for Forever and Retail."""
import argparse
from pathlib import Path
import re
from zipfile import ZipFile, ZipInfo, ZIP_STORED

ROOT = Path(__file__).resolve().parents[1]
ADDON = "EkoSystem"
MODULES = ("EkoUI", "EkoBags")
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


def manifest():
    toc = ROOT / f"{ADDON}.toc"
    lines = toc.read_text(encoding="utf-8").splitlines()
    meta = dict(line[3:].split(": ", 1) for line in lines if line.startswith("## "))
    require(set(meta["Interface"].split(", ")) == {"120107", "16001"}, "Interface mismatch")
    require("Notes" in meta and all("Notes-" + code in meta for code in LANGUAGES[1:] + ["enGB"]),
            "Missing localized notes")
    require(not {"Dependencies", "RequiredDeps", "Dep"}.intersection(meta), "EkoSystem must load on its own")
    require(set(meta["SavedVariables"].split(", ")) == {"EkoUIDB", "EkoBagsDB"}, "Missing saved settings")
    files = [ROOT / line.replace("\\", "/") for line in lines if line and not line.startswith("#")]
    sources = {p for module in MODULES for p in (ROOT / module).rglob("*.lua")}
    require(len(files) == len(set(files)) and set(files) == sources,
            "Missing, unlisted or repeated Lua source")
    order = [p.relative_to(ROOT).parts[0] for p in files]
    require(order == sorted(order, key=MODULES.index), "Load EkoUI first, then each module in order")
    for module in MODULES:
        locales = [p.name for p in files if p.parent == ROOT / module / "Locales"]
        require(locales and locales[0] == "enUS.lua", f"{module}: fallback locale must load first")
        translations(module)
    return meta["Version"], [toc] + files


def write_package(version, files):
    destination = ROOT / "dist" / f"{ADDON}-{version}.zip"
    destination.parent.mkdir(exist_ok=True)
    with ZipFile(destination, "w") as archive:
        for path in files:
            entry = ZipInfo(f"{ADDON}/{path.relative_to(ROOT).as_posix()}")
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            # Keep tiny Lua packages byte-identical across zlib and zlib-ng builds.
            archive.writestr(entry, path.read_bytes().replace(b"\r\n", b"\n"), compress_type=ZIP_STORED)
    with ZipFile(destination) as archive:
        require(archive.testzip() is None, f"{destination}: CRC error")
        names = archive.namelist()
        require([n for n in names if n.endswith(".toc")] == ["EkoSystem/EkoSystem.toc"],
                "Expected one EkoSystem addon entry")
        require(names == [f"{ADDON}/{p.relative_to(ROOT).as_posix()}" for p in files], "Archive contents differ")
    print(f"{destination.name}: verified {len(files)} files")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Validate without building")
    args = parser.parse_args()
    version, files = manifest()
    if not args.check:
        write_package(version, files)


if __name__ == "__main__":
    main()
