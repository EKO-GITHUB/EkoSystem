"""Generate zone levels and fishing skill from Forever client data and a reviewed table."""
import argparse
from collections import defaultdict
import csv
from pathlib import Path

BUILD = "1.60.1.71619"
OUTPUT = Path(__file__).resolve().parents[1] / "EkoMaps" / "ZoneData.lua"
ZONE = "3"        # UiMap.Type, also used for cities
OPEN_WORLD = "116"  # GroupFinderActivity.GroupFinderCategoryID

# Their single exploration tag says nothing about the level of a place.
WITHOUT_LEVEL = {"Stormwind City", "Orgrimmar", "Ironforge", "Thunder Bluff", "Darnassus", "Undercity", "Moonglade"}

# (skill to start, skill at which no fish gets away) -> zones. The server
# keeps these values, so they come from the original game. See the sources
# in docs/research/map-zones.md before adding a zone.
FISHING = {
    (1, 25): ["Dun Morogh", "Durotar", "Elwynn Forest", "Mulgore", "Teldrassil", "Tirisfal Glades"],
    (1, 75): ["The Barrens", "Darkshore", "Loch Modan", "Silverpine Forest", "Westfall", "Stormwind City",
              "Orgrimmar", "Ironforge", "Thunder Bluff", "Darnassus", "Undercity"],
    (55, 150): ["Ashenvale", "Duskwood", "Hillsbrad Foothills", "Redridge Mountains", "Stonetalon Mountains",
                "Wetlands"],
    (130, 225): ["Alterac Mountains", "Arathi Highlands", "Desolace", "Dustwallow Marsh", "Stranglethorn Vale",
                 "Swamp of Sorrows", "Thousand Needles"],
    (205, 300): ["Azshara", "Felwood", "Feralas", "The Hinterlands", "Moonglade", "Tanaris", "Un'Goro Crater",
                 "Western Plaguelands"],
    (330, 425): ["Burning Steppes", "Deadwind Pass", "Eastern Plaguelands", "Silithus", "Winterspring"],
}
# No source lists a value. Never estimate one.
UNLISTED = {"Badlands", "Blasted Lands", "Searing Gorge", "Zephras Isle", "Riverglades", "Shen'dralas", "Mount Hyjal"}


def levels(name, tags, window):
    """Return (minimum, maximum) or None, and the tags left out."""
    if name in WITHOUT_LEVEL or not tags and not window:
        return None, []
    if not tags:
        return window, []
    low, high = window or (1, 60)
    kept = sorted(tag for tag in tags if low <= tag[0] <= high)
    dropped = sorted(tag for tag in tags if tag not in kept)
    # One tag far above the rest marks a dungeon entrance or a similar spot.
    if len(kept) > 1 and kept[-1][0] - kept[-2][0] > 5:
        dropped.append(kept.pop())
    if not kept:
        raise ValueError(f"No level left for {name}")
    # A starting area has no tag of its own.
    return (1 if low == 1 and window else kept[0][0], kept[-1][0]), dropped


def generate(folder, build):
    def records(table):
        with (folder / f"{build}-{table}.csv").open(encoding="utf-8-sig") as source:
            return list(csv.DictReader(source))

    areas, children = {}, defaultdict(list)
    for r in records("AreaTable"):
        areas[int(r["ID"])] = r
        children[int(r["ParentAreaID"])].append(int(r["ID"]))

    def tags(area):
        level = int(areas[area]["ExplorationLevel"])
        found = [(level, areas[area]["AreaName_lang"])] if level > 0 else []
        for child in children[area]:
            found += tags(child)
        return found

    windows = {r["FullName_lang"]: (int(r["MinLevel"]), int(r["MaxLevelSuggestion"]))
               for r in records("GroupFinderActivity") if r["GroupFinderCategoryID"] == OPEN_WORLD}
    fishing = {name: skills for skills, names in FISHING.items() for name in names}
    if len(fishing) != sum(map(len, FISHING.values())) or UNLISTED.intersection(fishing):
        raise ValueError("A zone has two fishing entries")

    zones = {int(r["ID"]): r["Name_lang"] for r in records("UiMap") if r["Type"] == ZONE}
    assigned = {int(r["UiMapID"]): int(r["AreaID"]) for r in records("UiMapAssignment") if r["AreaID"] != "0"}
    zones = {key: name for key, name in zones.items() if key in assigned}
    if len(set(zones.values())) != len(zones) or set(zones.values()) != UNLISTED.union(fishing):
        raise ValueError("Review the fishing table for new, renamed or repeated zones")

    lines, unused, report = [], set(windows), []
    for key, name in sorted(zones.items()):
        # The Hinterlands is listed without its article.
        match = name if name in windows else name.removeprefix("The ")
        unused.discard(match)
        found = tags(assigned[key])
        level, dropped = levels(name, found, windows.get(match))
        report += [f"  {name}: left out {area} at {tag}" for tag, area in dropped]
        if level and not 1 <= level[0] <= level[1] <= 60:
            raise ValueError((name, level))
        values = [*(level or ("nil", "nil")), *fishing.get(name, ())]
        if level or name in fishing:
            lines.append(f"    [{key}] = {{ {', '.join(map(str, values))} }}, -- {name}")
        else:
            report.append(f"  {name}: no data")
    if unused:
        raise ValueError(f"No map for {sorted(unused)}")
    print(f"{build}: {len(lines)} zones and cities")
    print("\n".join(report))
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--build", default=BUILD, help="With --check, compare the exports of another build")
    args = parser.parse_args()
    if args.build != BUILD and not args.check:
        parser.error("Review the new build and update BUILD before writing")
    text = f"""-- Generated by tools/map_zones.py. See docs/research/map-zones.md.
-- Lowest and highest level, then the fishing skill to start and the skill at which
-- no fish gets away, by UI map. An unknown value stays empty. Never estimate one.
local _, M = ...
if not WOW_PROJECT_CAMELOT or WOW_PROJECT_ID ~= WOW_PROJECT_CAMELOT then return end

-- {BUILD}
M.zones = {{
{generate(args.folder, args.build)}
}}
"""
    if args.check:
        if OUTPUT.read_text(encoding="utf-8") != text:
            raise SystemExit("Zone data differs from reviewed data")
    else:
        OUTPUT.write_text(text, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
