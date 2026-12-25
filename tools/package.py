"""Validate EkoSystem and build a single reproducible archive for Forever and Retail."""
import argparse
from pathlib import Path
import re
import xml.etree.ElementTree as ET
from zipfile import ZipFile, ZipInfo, ZIP_STORED

ROOT = Path(__file__).resolve().parents[1]
ADDON = "EkoSystem"
MODULES = ("EkoUI", "EkoBags", "EkoMerchants", "EkoTools", "EkoMaps", "EkoSocial", "EkoMinimaps")
RETIRED = "EkoMerchant"  # Renamed to EkoMerchants in 0.44.0.
# WoW discovers these at the addon roots, outside the TOC file lists.
BINDINGS = {"EkoUI": "Bindings.xml", "EkoMerchants": "EkoMerchants/Bindings.xml",
            "EkoSocial": "EkoSocial/Bindings.xml"}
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


def installed_name(path):
    relative = path.relative_to(ROOT)
    if relative.parts[0] == "EkoUI" or len(relative.parts) == 1:
        relative = ADDON / relative
    return relative.as_posix()


def validate_style(path):
    if path == ROOT / "EkoUI" / "Widgets.lua":
        return
    for line, code in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
        if code.lstrip().startswith("--"):
            continue
        direct = re.search(r":(?:CreateFontString|CreateTexture|SetFont|SetFontObject|SetTexture|"
                           r"SetTextColor|SetColorTexture|SetVertexColor)\s*\(|['\"]GameFont|\|c[fF]{2}|"
                           r"CreateFrame\s*\(\s*['\"]Button['\"]", code)
        require(not direct, f"{path}:{line}: use EkoUI widgets and design tokens")


def validate_texture(path):
    data = path.read_bytes()
    # Symbol sheets use a tintable alpha mask. AddOns icons remain opaque.
    sheets = {"Settings.tga": (512, 256, 32, 8), "Travel.tga": (256, 128, 32, 8),
              "Services.tga": (256, 256, 32, 8),
              "SocialGlyph.tga": (64, 64, 32, 8), "MinimapGlyph.tga": (64, 64, 32, 8)}
    width, height, bits, alpha = sheets.get(path.name, (64, 64, 24, 0))
    header = bytes([0, 0, 2] + [0] * 9) + width.to_bytes(2, "little") + height.to_bytes(2, "little") + bytes([bits, alpha])
    require(data.startswith(header) and len(data) == 18 + width * height * (bits // 8), f"{path}: invalid TGA export")
    if alpha:
        mask = data[21::4]
        require(min(mask) == 0 and max(mask) == 255, f"{path}: missing transparency")


def validate_bindings(path):
    try:
        root = ET.parse(path).getroot()
    except ET.ParseError as error:
        raise ValueError(f"{path}: invalid bindings XML") from error
    require(root.tag == "Bindings" and len(root), f"{path}: missing bindings")
    seen = set()
    for entry in root:
        name = entry.get("name")
        require(entry.tag == "Binding" and name and name not in seen and not len(entry)
                and entry.attrib == {"name": name, "category": "BINDING_HEADER_EKOSYSTEM"}
                and re.fullmatch(r"EkoSystem\.Bindings\.\w+\(\)", (entry.text or "").strip()),
                f"{path}: expected a unique, unassigned EkoSystem binding")
        seen.add(name)


def manifest(module):
    core = module == "EkoUI"
    name = ADDON if core else module
    folder = ROOT if core else ROOT / module
    toc = folder / f"{name}.toc"
    lines = toc.read_text(encoding="utf-8").splitlines()
    meta = dict(line[3:].split(": ", 1) for line in lines if line.startswith("## "))
    require(set(meta["Interface"].split(", ")) == {"120107", "16001"}, f"{name}: interface mismatch")
    require("Notes" in meta and all("Notes-" + code in meta for code in LANGUAGES[1:] + ["enGB"]),
            f"{name}: missing localized notes")
    require(meta["Group"] == ADDON and meta["Title"] == f"|cffcfdeef{name}|r", f"{name}: group or title")
    deps = {key: meta[key] for key in ("Dependencies", "RequiredDeps", "Dep") if key in meta}
    require(deps == ({} if core else {"Dependencies": ADDON}), f"{name}: dependency mismatch")
    if module == "EkoBags":
        require(meta.get("DefaultState") == "disabled", "EkoBags must default to disabled")
    if core:
        require(set(meta["SavedVariables"].split(", ")) == {"EkoUIDB", "EkoBagsDB"}, "Missing saved settings")
    else:
        require("SavedVariables" not in meta, f"{name}: EkoSystem owns account data")
    files = [folder / line.replace("\\", "/") for line in lines if line and not line.startswith("#")]
    sources = (ROOT / module).rglob("*.lua")
    require(len(files) == len(set(files)) and sorted(map(installed_name, files)) == sorted(map(installed_name, sources)),
            f"{name}: missing, unlisted, mis-cased or repeated Lua source")
    locales = [p.name for p in files if p.parent == ROOT / module / "Locales"]
    require(locales and locales[0] == "enUS.lua", f"{module}: fallback locale must load first")
    translations(module)
    for path in files:
        validate_style(path)
    if module in BINDINGS:
        bindings = ROOT / BINDINGS[module]
        require(bindings.name in {p.name for p in folder.iterdir()}, f"{name}: missing or mis-cased Bindings.xml")
        validate_bindings(bindings)
        files.append(bindings)
    media = sorted((ROOT / module / "Media").glob("*.tga"))
    for texture in media:
        validate_texture(texture)
    paths = {"Interface/AddOns/" + installed_name(texture) for texture in media}
    icon = meta["IconTexture"].replace("\\", "/")
    core_icons = {"Interface/AddOns/" + installed_name(p) for p in (ROOT / "EkoUI/Media").glob("*.tga")}
    require(icon in paths | core_icons and icon.endswith("/" + name + ".tga"), f"{name}: missing AddOns icon")
    references = {asset.replace("\\", "/") for path in files for asset in
                  re.findall(r"\[\[(Interface\\AddOns\\[^]]+\.tga)\]\]", path.read_text(encoding="utf-8"))}
    require(paths == references, f"{name}: missing or unused media {paths ^ references}")
    return meta["Version"], [toc] + files + media


def payload(path):
    data = path.read_bytes()
    if path.suffix in (".lua", ".toc", ".xml"):
        return data.replace(b"\r\n", b"\n")
    return data


def write_package(version, files):
    destination = ROOT / "dist" / f"{ADDON}-{version}.zip"
    destination.parent.mkdir(exist_ok=True)
    with ZipFile(destination, "w") as archive:
        for path in files:
            entry = ZipInfo(installed_name(path))
            entry.create_system = 3
            entry.external_attr = 0o100644 << 16
            archive.writestr(entry, payload(path), compress_type=ZIP_STORED)
    with ZipFile(destination) as archive:
        require(archive.testzip() is None, f"{destination}: CRC error")
        names = archive.namelist()
        addons = [ADDON, *MODULES[1:]]
        require([n for n in names if n.endswith(".toc")] == [f"{addon}/{addon}.toc" for addon in addons],
                "Incorrect addon layout")
        require(names == [installed_name(p) for p in files], "Archive contents differ")
        for path in files:
            if path.suffix == ".tga":
                require(archive.read(installed_name(path)) == path.read_bytes(), f"Texture changed: {path}")
    print(f"{destination.name}: verified {len(files)} files")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="Validate without building")
    args = parser.parse_args()
    version, files = manifest("EkoUI")
    for module in MODULES[1:]:
        release, contents = manifest(module)
        require(release == version, f"{module}: version mismatch")
        files.extend(contents)
    if not args.check:
        write_package(version, files)


if __name__ == "__main__":
    main()
