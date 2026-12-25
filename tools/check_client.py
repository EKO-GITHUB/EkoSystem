"""Read-only comparison of local source with a Battle.net WoW installation."""
import argparse
import os
from pathlib import Path
import sys

from package import ADDON, MODULES, RETIRED, installed_name, manifest, payload


def build(client):
    if not (client / "Wow.exe").is_file():
        raise ValueError(f"No Wow.exe in {client}")
    flavor = (client / ".flavor.info").read_text(encoding="utf-8-sig").splitlines()[1].strip()
    if flavor not in {"wowf", "wow"}:
        raise ValueError("Select the _forever_ or _retail_ client folder")
    rows = (client.parent / ".build.info").read_text(encoding="utf-8-sig").splitlines()
    columns = [field.split("!")[0] for field in rows[0].split("|")]
    for row in rows[1:]:
        record = dict(zip(columns, row.split("|")))
        if record.get("Active") == "1" and record.get("Product") == flavor:
            return record["Version"]
    raise ValueError(f"No active build record for {flavor}")


def metadata(toc, key):
    for line in toc.read_text(encoding="utf-8-sig").splitlines():
        if line.startswith("## " + key + ":"):
            return line.split(":", 1)[1].strip()
    raise ValueError(f"Missing {key} in {toc}")


def check(client, require_current):
    version = build(client)
    major, minor, patch, _ = map(int, version.split("."))
    # A packaging hint only. The fourth return of GetBuildInfo in game is authoritative.
    interface = str(major * 10000 + minor * 100 + patch)
    print(f"{client.name} {version}, expected interface {interface}")
    addons = client / "Interface" / "AddOns"
    current = True
    for module in MODULES:
        release, files = manifest(module)
        name = ADDON if module == "EkoUI" else module
        if interface not in [v.strip() for v in metadata(files[0], "Interface").split(",")]:
            raise ValueError(f"{name}: review interface {interface} in game before updating the manifest")
        installed = addons / installed_name(files[0])
        if not installed.is_file():
            print(f"{name}: absent, local {release}")
            current = False
            continue
        missing, changed = 0, 0
        for path in files:
            target = addons / installed_name(path)
            if not target.is_file():
                missing += 1
            elif target.read_bytes() != payload(path):
                changed += 1
        print(f"{name}: installed {metadata(installed, 'Version')}, local {release}, "
              f"{missing} missing, {changed} different")
        current = current and missing == 0 and changed == 0
    if (addons / ADDON / "EkoBags" / "Init.lua").exists():
        print("Legacy nested EkoBags detected. See the alpha.2 upgrade notes.")
        current = False
    if (addons / RETIRED / f"{RETIRED}.toc").exists():
        print(f"Leftover {RETIRED} detected. Delete the folder. See the upgrade notes in the player guide.")
        current = False
    return int(require_current and not current)


def main():
    default = Path(os.environ.get("ProgramFiles(x86)", "C:/Program Files (x86)")) / "World of Warcraft"
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--client", type=Path, default=default / "_forever_", help="Installed client directory")
    parser.add_argument("--require-current", action="store_true", help="Fail if any local release file differs")
    args = parser.parse_args()
    try:
        return check(args.client, args.require_current)
    except (ValueError, OSError, IndexError, KeyError) as error:
        print(f"Client check incomplete: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
