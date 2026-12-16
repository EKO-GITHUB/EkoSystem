"""Prepare CurseForge metadata for a version bump. Never contact CurseForge."""
import argparse
import json
import re
import subprocess

from package import ADDON, MODULES, ROOT

TOC = f"{ADDON}.toc"
CHANNELS = ("alpha", "beta", "release")


def version_key(version):
    match = re.fullmatch(r"([0-9]+)\.([0-9]+)\.([0-9]+)(?:-(alpha|beta)\.([0-9]+))?", version)
    if not match:
        raise ValueError(f"Expected X.Y.Z, X.Y.Z-alpha.N or X.Y.Z-beta.N, got {version!r}")
    major, minor, patch, channel, number = match.groups()
    return int(major), int(minor), int(patch), CHANNELS.index(channel or "release"), int(number or 0)


def game_version(interface):
    major, rest = divmod(int(interface), 10000)
    minor, patch = divmod(rest, 100)
    return f"{major}.{minor}.{patch}"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, encoding="utf-8").strip()


def prepare(before):
    """Compare the pre-push main tip with the checkout, including multi-commit pushes."""
    previous = git("show", f"{before}:{TOC}")
    current = git("show", f"HEAD:{TOC}")
    old, = re.findall(r"^## Version: (.+)$", previous, re.M)
    version, = re.findall(r"^## Version: (.+)$", current, re.M)
    if version == old:
        return None
    key = version_key(version)
    if key <= version_key(old):
        raise ValueError(f"Refusing to publish {version} after {old}. Increase the addon version.")

    # Include changes from earlier pushes at the old version, even across PR merges.
    base = git("log", "--first-parent", "-1", "--format=%H", "-G^## Version:", before, "--", TOC)
    if not base:
        raise ValueError("Cannot find the previous version commit. Check out the full history.")
    paths = [f":(glob){module}/**/*.{ext}" for module in MODULES for ext in ("lua", "tga", "toc")]
    notes = git("log", "--no-merges", "--format=- %s", f"{base}..HEAD", "--", TOC, *paths)
    if not notes:
        raise ValueError("No addon commit titles found for the CurseForge changelog")
    interfaces, = re.findall(r"^## Interface: (.+)$", current, re.M)
    metadata = {
        "displayName": f"{ADDON} {version}",
        "releaseType": CHANNELS[key[3]],
        "gameVersionNames": [game_version(value) for value in interfaces.split(",")],
        "changelog": notes,
        "changelogType": "text",
        "isMarkedForManualRelease": False,
    }
    return version, metadata


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", help="Commit on main immediately before the push")
    args = parser.parse_args()
    release = prepare(args.before)
    if release:
        version, metadata = release
        destination = ROOT / "dist" / "curseforge.json"
        destination.parent.mkdir(exist_ok=True)
        destination.write_text(json.dumps(metadata, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        # Only the validated version goes to GITHUB_OUTPUT. Commit titles stay in JSON.
        print(f"version={version}")


if __name__ == "__main__":
    main()
