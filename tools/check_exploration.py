"""Audit EkoMaps against the exploration criteria in offline DB2 exports. See docs/research/map-art.md."""
import argparse
import csv
from collections import defaultdict
from pathlib import Path
import subprocess

from map_art import FOREVER, RETAIL

# Forever still points many criteria at the old overlay set. Pair those
# layouts with the reviewed current art for the same zone, never by name.
FOREVER_ART = {
    1194: 2169, 1202: 2181, 1205: 2133, 1206: 2147, 1207: 2159, 1209: 2148,
    1210: 2126, 1211: 2158, 1212: 2164, 1213: 2134, 1214: 2154, 1215: 2162,
    1216: 2151, 1220: 2157, 1224: 2149, 1228: 2153, 1233: 2150, 1235: 2152,
    1236: 2156, 1238: 2160, 1239: 2161, 1240: 2165, 1243: 2166, 1244: 2180,
    1247: 2171, 1248: 2167, 1249: 2182, 1250: 2178, 1251: 2130, 1252: 2170,
    1253: 2173, 1254: 2179, 1259: 2168, 1260: 2174, 1261: 2184, 1263: 2175,
    1264: 2177, 1266: 2185,
}

# Load the actual checklist data. No DB2 text is evaluated as Lua.
READ_ART = """
WOW_PROJECT_CAMELOT = 1
for _, project in ipairs({1, 2}) do
    WOW_PROJECT_ID = project
    local M = {}
    assert(loadfile("EkoMaps/MapArt.lua"))("EkoMaps", M)
    for id, art in pairs(M.terrainIndex()) do
        for _, row in ipairs(art) do
            print(project, id, row.achievement or 0, row.criterion or 0, row.asset or 0, row[5] or 0, unpack(row.ids))
        end
    end
end
"""


def objectives(folder, build):
    def records(name):
        with (folder / f"{build}-{name}.csv").open(encoding="utf-8-sig", newline="") as src:
            yield from csv.DictReader(src)

    first_tiles = {int(r["WorldMapOverlayID"]): int(r["FileDataID"]) for r in records("WorldMapOverlayTile")
                   if r["LayerIndex"] == r["RowIndex"] == r["ColIndex"] == "0"}
    overlays = {int(r["ID"]): r for r in records("WorldMapOverlay")}
    assets = {int(r["ID"]): int(r["Asset"]) for r in records("Criteria") if r["Type"] == "43"}
    children = defaultdict(list)
    for row in records("CriteriaTree"):
        children[int(row["Parent"])].append((int(row["ID"]), int(row["CriteriaID"])))
    for achievement in records("Achievement"):
        root = int(achievement["Criteria_tree"])
        if not root:
            continue
        pending = [root]
        while pending:
            for node, criterion in children[pending.pop()]:
                pending.append(node)
                if criterion not in assets:
                    continue
                asset = assets[criterion]
                overlay = overlays[asset]
                art = int(overlay["UiMapArtID"])
                if build == FOREVER:
                    art = FOREVER_ART.get(art, art)
                ids = {int(overlay[f"AreaID_{i}"]) for i in range(4)} - {0}
                yield art, (int(achievement["ID"]), criterion, asset), first_tiles.get(asset), ids


def check(folder, lua):
    layouts = defaultdict(list)
    result = subprocess.run([lua, "-"], input=READ_ART, text=True, capture_output=True,
                            cwd=Path(__file__).resolve().parents[1], check=True)
    for line in result.stdout.splitlines():
        project, art, achievement, criterion, asset, tile, *ids = map(int, line.split())
        layouts[project, art].append(((achievement, criterion, asset), tile, set(ids)))

    errors = []
    for project, build in enumerate((FOREVER, RETAIL), 1):
        checked, skipped = 0, 0
        explicit = {(art, key) for (client, art), rows in layouts.items() if client == project
                    for key, _, _ in rows if key[0]}
        for art, key, first, ids in objectives(folder, build):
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
                break
            else:
                errors.append(f"{build} art {art} misses {key} for areas {sorted(ids)}")
        for art, key in sorted(explicit):
            errors.append(f"{build} art {art} has stale objective {key}")
        print(f"{build}: checked {checked} exploration criteria, {skipped} on unsupported layouts")
        expected = (549, 0) if build == FOREVER else (1778, 12)
        if (checked, skipped) != expected:
            errors.append(f"{build}: review changes to the number of criteria (expected {expected})")
    if errors:
        raise SystemExit("\n".join(errors))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, help="directory of <build>-<table>.csv exports")
    parser.add_argument("--lua", default="lua5.1", help="Lua 5.1 executable")
    args = parser.parse_args()
    check(args.folder, args.lua)
