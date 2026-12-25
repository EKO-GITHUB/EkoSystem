"""Prepare CurseForge metadata for a version bump. Never contact CurseForge."""
import argparse
import json
import re
import subprocess

from package import ADDON, BINDINGS, MODULES, ROOT

TOC = f"{ADDON}.toc"
LEGACY_TOC = "EkoUI/EkoUI.toc"  # The suite manifest before 0.1.0-alpha.2.
RETIRED = "EkoMerchant"  # The changelog covers all history, including this folder from before 0.44.0.
SUFFIX_ORDER = {"alpha": 0, "beta": 1, None: 2}


def version_key(version):
    match = re.fullmatch(r"([0-9]+)\.([0-9]+)\.([0-9]+)(?:-(alpha|beta)\.([0-9]+))?", version)
    if not match:
        raise ValueError(f"Expected X.Y.Z, X.Y.Z-alpha.N or X.Y.Z-beta.N, got {version!r}")
    major, minor, patch, suffix, number = match.groups()
    return int(major), int(minor), int(patch), SUFFIX_ORDER[suffix], int(number or 0)


def game_version(interface):
    major, rest = divmod(int(interface), 10000)
    minor, patch = divmod(rest, 100)
    return f"{major}.{minor}.{patch}"


def git(*args):
    return subprocess.check_output(["git", *args], cwd=ROOT, encoding="utf-8").strip()


def version_at(revision):
    path = TOC if git("ls-tree", "--name-only", revision, "--", TOC) else LEGACY_TOC
    version, = re.findall(r"^## Version: (.+)$", git("show", f"{revision}:{path}"), re.M)
    return version


def changelog(version):
    if git("rev-parse", "--is-shallow-repository") == "true":
        raise ValueError("Check out the full history to build the CurseForge changelog.")

    # A merge introduces a version on main. Its branch commits supply the titles.
    changes = git("log", "--first-parent", "--reverse", "--format=%H", "-G^## Version:",
                  "--", TOC, LEGACY_TOC)
    releases = {}
    for commit in changes.splitlines():
        releases.setdefault(version_at(commit), commit)
    if not releases or next(reversed(releases)) != version:
        raise ValueError(f"Cannot find the latest version change for {version}.")

    # Each bump closes the range since the previous bump. Include the push tail too.
    releases[version] = "HEAD"
    paths = [f":(glob){module}/**/*.{ext}" for module in (*MODULES, RETIRED) for ext in ("lua", "tga", "toc")]
    paths += [*BINDINGS.values(), f"{RETIRED}/Bindings.xml"]
    sections = []
    base = None
    for name, tip in releases.items():
        revisions = f"{base}..{tip}" if base else tip
        notes = git("log", "--full-history", "--no-merges", "--format=- %s",
                    revisions, "--", TOC, *paths)
        if not notes:
            raise ValueError(f"No addon commit titles found for {name} in the CurseForge changelog")
        sections.append(f"{ADDON} {name}\n{notes}")
        base = tip
    return "\n\n".join(reversed(sections))


def prepare(before):
    """Compare the pre-push main tip with the checkout, including multi-commit pushes."""
    old = version_at(before)
    current = git("show", f"HEAD:{TOC}")
    version, = re.findall(r"^## Version: (.+)$", current, re.M)
    if version == old:
        return None
    if version_key(version) <= version_key(old):
        raise ValueError(f"Refusing to publish {version} after {old}. Increase the addon version.")

    interfaces, = re.findall(r"^## Interface: (.+)$", current, re.M)
    metadata = {
        "displayName": f"{ADDON} {version}",
        "releaseType": "release",
        "gameVersionNames": [game_version(value) for value in interfaces.split(",")],
        "changelog": changelog(version),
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
