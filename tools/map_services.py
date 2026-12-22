"""Generate the Forever service index from an installed QuestieDB and reviewed map records.

QuestieDB and Questie are read as text. No addon code runs. Only IDs, flags,
factions and coordinates are used. See docs/research/map-services.md.
"""
import argparse
import base64
from collections import Counter, defaultdict
import csv
import math
from pathlib import Path
import re
import statistics
import struct

BUILD = "1.60.1.71542"
OUTPUT = Path(__file__).resolve().parents[1] / "EkoMaps" / "ServiceData.lua"

# NPC flags from the client generation shared by Classic and Forever.
VENDOR, FLIGHT, TRAINER, INNKEEPER = 4, 8, 16, 128
FLAGS = {"innkeeper": 128, "banker": 256, "auctioneer": 4096, "repair": 16384,
         "stable": 8192, "battlemaster": 2048, "spirithealer": 32}

# Representative goods. A vendor selling any of them belongs to the category.
GOODS = {
    "reagents": [17031, 17032, 17020, 17030, 17029, 17028, 17033, 5565, 16583,
                 17034, 17026, 17035, 17021, 17038, 17036, 17037,
                 5140, 2928, 8924, 5173, 2930, 8923],
    "food": [159, 1179, 1205, 1708, 1645, 8766, 117, 2287, 3770, 3771, 4599, 8952,
             4540, 4541, 4542, 4544, 4601, 8950, 4536, 4537, 4538, 4539, 4602, 8953,
             787, 4592, 4593, 4594, 8957, 414, 422, 1707, 3927, 8932,
             4604, 4605, 4606, 4607, 4608, 8948],
    "ammo": [2512, 2515, 2516, 2519, 3030, 3033, 11284, 11285],
    "tradegoods": [2320, 2321, 4291, 8343, 14341, 2324, 2325, 2604, 2605, 4340, 4341, 4342,
                   3371, 3372, 8925, 2880, 3466, 3857, 4289, 2678, 4399, 4400, 4470, 6217],
    "supplies": [4496, 4497, 4498, 4499, 118, 858, 929, 1710, 3928, 13446,
                 2455, 3385, 3827, 6149, 13443, 13444],
}

CLASSES = {"WARRIOR": "w", "PALADIN": "a", "HUNTER": "h", "ROGUE": "r", "PRIEST": "p",
           "SHAMAN": "s", "MAGE": "m", "WARLOCK": "l", "DRUID": "d"}
# Questie file -> letter and SkillLine.ID
PROFESSIONS = {"Alchemy": ("a", 171), "Blacksmithing": ("b", 164), "Cooking": ("c", 185),
               "Enchanting": ("e", 333), "Engineering": ("g", 202), "FirstAid": ("f", 129),
               "Fishing": ("i", 356), "Herbalism": ("h", 182), "Leatherworking": ("l", 165),
               "Mining": ("m", 186), "Riding": ("r", 762), "Skinning": ("s", 393), "Tailoring": ("t", 197)}
STATIONS = {"anvil": ("a", b"Anvil"), "forge": ("f", b"Forge"), "moonwell": ("m", b"Moonwell"),
            "alchemyLab": ("l", b"Alchemy Lab")}
ORDER = ["innkeeper", "mailbox", "banker", "auctioneer", "repair", "stable", "battlemaster",
         "spirithealer", "meetingstone", "classtrainer", "professiontrainer", "weaponmaster",
         "reagents", "food", "ammo", "tradegoods", "supplies", "station"]

# A 16-unit marker on the 1002 x 668 native map canvas.
OVERLAP = 16/1002, 16/668


def cbor(data):
    at = 0

    def item():
        nonlocal at
        head = data[at]
        at += 1
        kind, count = head >> 5, head & 31
        if kind == 7:
            if count in (25, 26, 27):
                size = 1 << (count-24)
                value = struct.unpack(">" + "efd"[count-25], data[at:at+size])[0]
                at += size
                return value
            return {20: False, 21: True}.get(count)
        if count == 31:
            raise ValueError("Unexpected indefinite length")
        if count >= 24:
            size = 1 << (count-24)
            count = int.from_bytes(data[at:at+size], "big")
            at += size
        if kind == 0:
            return count
        if kind == 1:
            return -1-count
        if kind in (2, 3):
            value = data[at:at+count]
            at += count
            return value
        if kind == 4:
            return [item() for _ in range(count)]
        if kind == 5:
            result = {}
            for _ in range(count):
                key = item()
                result[key] = item()
            return result
        return item()

    return item()


def fields(value):
    """Lua serializes a table with keys 1..n as an array. AreaID 1 is Dun Morogh."""
    if isinstance(value, list):
        return {i+1: v for i, v in enumerate(value)}
    return value or {}


def database(path):
    raw = {}
    pattern = re.compile(r"## X-((?:Npc|Object|Item)-\d+-(?:S|\d+)(?:-\d+)?): (\S+)")
    with path.open(encoding="utf-8") as source:
        for line in source:
            match = pattern.match(line)
            if match:
                raw[match[1]] = match[2]
    result = {"Npc": defaultdict(dict), "Object": defaultdict(dict), "Item": defaultdict(dict)}
    wanted = {("Npc", "S"), ("Npc", "7"), ("Object", "S"), ("Object", "4"), ("Item", "14")}
    for key, value in raw.items():
        parts = key.split("-")
        if len(parts) != 3 or (parts[0], parts[2]) not in wanted:
            continue
        if value.startswith("~"):
            count = int(re.search(r"\d+", value)[0])
            value = "".join(raw[f"{key}-{i}"] for i in range(1, count+1))
        decoded = cbor(base64.b64decode(value))
        result[parts[0]][int(parts[1])][parts[2]] = decoded if parts[0] == "Item" else fields(decoded)
    return result


def ids(text):
    return [int(n) for n in re.findall(r"\d+", re.sub(r"--.*", "", text))]


def forever_block(path):
    text = path.read_text(encoding="utf-8")
    match = re.search(r"elseif Questie\.IsForever then\n(.*?)\n(?:else|end)", text, re.S)
    if not match:
        raise ValueError(f"No Forever list in {path.name}")
    return match[1]


def build(toc, folder):
    data = database(toc)
    menu = toc.parents[1] / "Questie" / "Modules"

    def records(table):
        with (folder / f"{BUILD}-{table}.csv").open(encoding="utf-8-sig") as source:
            return list(csv.DictReader(source))

    kinds = {r["ID"]: r["Type"] for r in records("UiMap")}
    # Zones and cities only. Instances and battlegrounds have no row of this type.
    zones = {int(r["AreaID"]): r for r in records("UiMapAssignment")
             if r["OrderIndex"] == "0" and r["AreaID"] != "0" and kinds[r["UiMapID"]] == "3"}

    def world(area, x, y):
        a, b, c, d = (float(zones[area][f"Region_{i}"]) for i in (0, 1, 3, 4))
        return c-(c-a)*y/100, d-(d-b)*x/100

    def spawns(record, key):
        for area, points in record.get(key, {}).items():
            for point in points:
                x, y = point[0], point[1]
                if area in zones and 0 < x < 100 and 0 < y < 100:
                    yield area, x, y

    npcs, people = {}, defaultdict(list)
    for ident, record in data["Npc"].items():
        row = record.get("S", {})
        name = row.get(1) or b""
        side = {b"A": "A", b"H": "H", b"AH": "B"}.get(row.get(13))
        if side and not name.startswith(b"[") and b"DND" not in name:
            npcs[ident] = (row.get(15) or 0, side, row.get(14) or b"", record)
            if npcs[ident][0] & (VENDOR | TRAINER | INNKEEPER | FLIGHT):
                for area, x, y in spawns(record, "7"):
                    people[zones[area]["MapID"]].append((*world(area, x, y), side))

    points = defaultdict(set)

    def add(kind, side, sub, record, key):
        for area, x, y in spawns(record, key):
            points[kind, int(zones[area]["UiMapID"]), side, sub].add((x/100, y/100))

    def npc(kind, ident, sub="", flag=0):
        if ident in npcs and npcs[ident][0] & flag == flag:
            add(kind, npcs[ident][1], sub, npcs[ident][3], "7")

    for ident in npcs:
        for kind, flag in FLAGS.items():
            npc(kind, ident, "", flag)
    for name, items in GOODS.items():
        vendors = {v for item in items for v in data["Item"].get(item, {}).get("14", [])}
        if not vendors:
            raise ValueError(name)
        for ident in vendors:
            npc(name, ident, "", VENDOR)
    trainers = forever_block(menu / "QuestieMenu" / "ClassTrainers.lua")
    for name, letter in CLASSES.items():
        listed = ids(re.search(r'\["%s"\] = \{(.*?)\}' % name, trainers, re.S)[1])
        for ident in listed:
            title = npcs[ident][2] if ident in npcs else b""
            npc("classtrainer", ident, {b"Pet Trainer": "x", b"Demon Trainer": "y"}.get(title, letter))
    for name, (letter, _) in PROFESSIONS.items():
        path = menu / "QuestieMenu" / "ProfessionTrainers" / (name + "Trainers.lua")
        for ident in ids(forever_block(path)):
            npc("professiontrainer", ident, letter)
    text = (menu / "QuestieMenu" / "WeaponTrainers.lua").read_text(encoding="utf-8")
    for ident in ids(re.search(r"not \(Questie\.IsCata.*?weaponTrainers = \{(.*?)\}", text, re.S)[1]):
        npc("weaponmaster", ident)

    factions = {int(r["ID"]): int(r["FactionGroup"]) | int(r["FriendGroup"]) for r in records("FactionTemplate")}
    inferred = Counter()

    # Most new mailboxes and all crafting stations have no faction. Use the side
    # of the staff around them, unless the other side is there or most serve both.
    def thing(kind, ident, sub=""):
        record = data["Object"][ident]
        group = factions.get(record["S"].get(6) or 0, 0) & 6
        if group in (2, 4):
            return add(kind, "A" if group == 2 else "H", sub, record, "4")
        for area, x, y in spawns(record, "4"):
            px, py = world(area, x, y)
            near = Counter(side for a, b, side in people[zones[area]["MapID"]] if math.hypot(a-px, b-py) < 80)
            side = "B"
            for own, other in ("AH", "HA"):
                if kind != "meetingstone" and near[own] >= 2 and not near[other] and near[own] >= near["B"]:
                    side = own
                    inferred[kind] += 1
            points[kind, int(zones[area]["UiMapID"]), side, sub].add((x/100, y/100))

    objects = {i: r["S"].get(1) or b"" for i, r in data["Object"].items() if r.get("S") and r.get("4")}
    text = (menu / "Map" / "ProfessionStations.lua").read_text(encoding="utf-8")
    listed = {}
    for name in STATIONS:
        block = re.search(r"\n    %s = \{(.*?)\n    \}," % name, text, re.S)[1]
        parts = re.findall(r"(?:\[Expansions\.Era\]|forever) = \{(.*?)\}", block, re.S)
        listed[name] = {i for part in parts for i in ids(part)}
    for ident, name in objects.items():
        if name == b"Mailbox":
            thing("mailbox", ident)
        elif name == b"Meeting Stone":
            thing("meetingstone", ident)
        elif b"DND" not in name and not name.startswith(b"Corrupt"):
            for key, (letter, ending) in STATIONS.items():
                if ident in listed[key] or name.endswith(ending):
                    thing("station", ident, letter)

    # Compare flight masters with Blizzard's own nodes. This catches a map
    # whose bounds changed between the two clients.
    nodes = defaultdict(list)
    for r in records("TaxiNodes"):
        nodes[r["ContinentID"]].append((float(r["Pos_0"]), float(r["Pos_1"])))
    errors = [min(math.dist(world(area, x, y), n) for n in nodes[zones[area]["MapID"]])
              for flags, _, _, record in npcs.values() if flags & FLIGHT
              for area, x, y in spawns(record, "7")]
    report = [f"{len(errors)} flight masters against TaxiNodes: median {statistics.median(errors):.1f}, "
              f"90% {sorted(errors)[int(len(errors)*.9)]:.1f}, maximum {max(errors):.1f} yards"]
    if len(errors) < 50 or max(errors) > 15:
        raise ValueError(report[0])
    return points, report + [f"Side inferred from nearby staff: {dict(inferred)}"]


def merge(found):
    """Keep one real position per group of markers that would cover each other."""
    rest, kept = sorted(found), []

    def near(p):
        return [q for q in rest if abs(p[0]-q[0]) < OVERLAP[0] and abs(p[1]-q[1]) < OVERLAP[1]]

    while rest:
        group = max((near(p) for p in rest), key=len)
        x, y = (sum(p[i] for p in group)/len(group) for i in (0, 1))
        kept.append(min(group, key=lambda p: (math.hypot(p[0]-x, p[1]-y), p)))
        rest = [p for p in rest if p not in group]
    return sorted(kept)


def generate(toc, folder):
    points, report = build(toc, folder)
    index, before, after = defaultdict(lambda: defaultdict(list)), Counter(), Counter()
    for (kind, key, side, sub), found in sorted(points.items()):
        kept = merge(found)
        before[kind] += len(found)
        after[kind] += len(kept)
        index[kind][key] += [f"{side}{sub}{min(9999, round(x*10000)):04d}{min(9999, round(y*10000)):04d}" for x, y in kept]
    lines = [
        "-- Generated by tools/map_services.py from QuestieDB. Locations: the Questie team,",
        "-- https://github.com/Questie/Questie. See docs/research/map-services.md.",
        "-- Each map has one string of records: side (Alliance, Horde or Both), an optional type",
        "-- letter, then x and y in hundredths of a percent. Only the displayed map is decoded.",
        "local _, M = ...",
        "if not WOW_PROJECT_CAMELOT or WOW_PROJECT_ID ~= WOW_PROJECT_CAMELOT then return end",
        "",
        "-- " + BUILD,
        "M.serviceTypes = {",
        "    classtrainer = { " + ", ".join(f'{v} = "{k}"' for k, v in CLASSES.items()) + ', x = "HUNTER", y = "WARLOCK" },',
        "    professiontrainer = { " + ", ".join(f"{a} = {b}" for a, b in PROFESSIONS.values()) + " },",
        "    station = { " + ", ".join(f'{v[0]} = "{k}"' for k, v in STATIONS.items()) + " },",
        "}",
        "M.services = {",
    ]
    for kind in ORDER:
        if not index[kind]:
            raise ValueError(kind)
        lines.append(f"    {kind} = {{")
        lines += [f'        [{key}] = "{"".join(rows)}",' for key, rows in sorted(index[kind].items())]
        lines.append("    },")
        report.append(f"{kind}: {after[kind]} markers from {before[kind]} positions on {len(index[kind])} maps")
    report.append(f"Total: {sum(after.values())} markers from {sum(before.values())} positions")
    return "\n".join(lines + ["}", ""]), report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("toc", type=Path, help="Installed QuestieDB_Forever.toc, with Questie beside its folder")
    parser.add_argument("folder", type=Path, help=f"Directory of {BUILD}-<table>.csv exports")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    text, report = generate(args.toc, args.folder)
    print("\n".join(report))
    if args.check:
        if OUTPUT.read_text(encoding="utf-8") != text:
            raise SystemExit("Service index differs from reviewed data")
    else:
        OUTPUT.write_text(text, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
