"""Audit EkoMaps against the exploration criteria in offline DB2 exports. See docs/research/map-art.md."""
import argparse
from collections import defaultdict
from pathlib import Path
import subprocess

from map_art import FOREVER, RETAIL, exploration_criteria

# Load the actual checklist data. No DB2 text is evaluated as Lua.
READ_ART = """
WOW_PROJECT_CAMELOT = 1
for _, project in ipairs({1, 2}) do
    WOW_PROJECT_ID = project
    local M = {}
    assert(loadfile("EkoMaps/MapArt.lua"))("EkoMaps", M)
    for id, art in pairs(M.terrainIndex()) do
        local criteria, assets = {}, {}
        for key, row in pairs(art.criteria or {}) do criteria[row] = key end
        for key, row in pairs(art.assets or {}) do assets[row] = key end
        for _, row in ipairs(art) do
            print(project, id, row.achievement or 0, row.criterion or 0, row.asset or 0, row[5] or 0,
                art.legacy or 0, criteria[row] or 0, assets[row] or 0, row.optional and 1 or 0, unpack(row.ids))
        end
    end
end
"""


def check(folder, lua):
    layouts, optional, shared = defaultdict(list), defaultdict(list), defaultdict(list)
    legacy = {}
    result = subprocess.run([lua, "-"], input=READ_ART, text=True, capture_output=True,
                            cwd=Path(__file__).resolve().parents[1], check=True)
    for line in result.stdout.splitlines():
        project, art, achievement, criterion, asset, tile, zone, goal, overlay, extra, *ids = map(int, line.split())
        layouts[project, art].append(((achievement, criterion, asset), tile, set(ids)))
        if project == 1:
            if extra:
                if goal or overlay or not tile:
                    raise SystemExit(f"art {art} cannot mark objective {goal} as optional")
                optional[art].append(ids[0])
            else:
                legacy[art, tile, asset] = (zone, goal, overlay)
        elif zone or goal or overlay or extra:
            raise SystemExit(f"unexpected Legacy metadata on Retail art {art}")

    errors = []
    for project, build in enumerate((FOREVER, RETAIL), 1):
        checked, skipped = 0, 0
        explicit = {(art, key) for (client, art), rows in layouts.items() if client == project
                    for key, _, _ in rows if key[0]}
        for art, key, first, ids in exploration_criteria(folder, build):
            if build == RETAIL and art == 1329 and (project, art) not in layouts:
                # The Maw requires player conditions and has no supported layout.
                skipped += 1
                continue
            checked += 1
            # Accept the actual image or a region whose every unlock
            # area qualifies. A shared area alone cannot prove credit.
            # Two achievements can refer to the same exploration asset.
            for target, tile, areas in layouts.get((project, art), ()):
                if not ids.intersection(areas):
                    continue
                if target[0]:
                    if target[2] != key[2]:
                        continue
                    explicit.discard((art, key))
                elif not (tile and tile == first or areas <= ids):
                    continue
                if build == FOREVER:
                    actual = legacy.pop((art, tile, target[2]), None)
                    if actual != key:
                        errors.append(f"{build} art {art} maps {actual} instead of {key}")
                    if not target[0] and areas < ids:
                        shared[art].append((sorted(areas), sorted(ids - areas)))
                break
            else:
                errors.append(f"{build} art {art} misses {key} for areas {sorted(ids)}")
        for art, key in sorted(explicit):
            errors.append(f"{build} art {art} has stale objective {key}")
        print(f"{build}: checked {checked} exploration criteria, {skipped} on unsupported layouts")
        expected = (549, 0) if build == FOREVER else (1778, 12)
        if (checked, skipped) != expected:
            errors.append(f"{build}: review changes to the number of criteria (expected {expected})")
    for art, ids in sorted(optional.items()):
        print(f"Forever art {art} map only: {sorted(ids)}")
    for art, pairs in sorted(shared.items()):
        print(f"Forever art {art} additional Legacy unlock IDs: {pairs}")
    if legacy:
        errors.append(f"stale Legacy bindings: {legacy}")
    if len(optional.pop(2031, ())) != 15 or len(optional) != 6 or sum(map(len, optional.values())) != 7:
        errors.append("review Forever map-only discoveries")
    if len(shared) != 21 or sum(map(len, shared.values())) != 34:
        errors.append("review Forever discoveries with additional Legacy unlock IDs")
    if errors:
        raise SystemExit("\n".join(errors))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, help="directory of <build>-<table>.csv exports")
    parser.add_argument("--lua", default="lua5.1", help="Lua 5.1 executable")
    args = parser.parse_args()
    check(args.folder, args.lua)
