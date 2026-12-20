"""Generate the optional travel marker index from reviewed map and transport records."""
import argparse
from collections import defaultdict
import csv
from pathlib import Path

FOREVER = "1.60.1.71542"
RETAIL = "12.1.7.71586"
OUTPUT = Path(__file__).resolve().parents[1] / "EkoMaps" / "TravelData.lua"

# UiMapID -> (TaxiNodes.ID, localized AreaTable.ID). Only ordinary flight
# masters, excluding transport anchors, quest flights and temporary towers.
FLIGHTS = {
    1413: [(25, 380), (77, 378), (80, 392)],
    1417: [(16, 320), (17, 321)],
    1418: [(21, 340)],
    1419: [(45, 1438)],
    1421: [(10, 228)],
    1422: [(66, 3197)],
    1423: [(67, 2268), (68, 2268)],
    1424: [(13, 272), (14, 271)],
    1425: [(43, 348), (76, 3317)],
    1427: [(74, 1446), (75, 1446)],
    1428: [(70, 251), (71, 2418)],
    1431: [(12, 42)],
    1432: [(8, 144)],
    1433: [(5, 69)],
    1434: [(18, 35), (19, 35), (20, 117)],
    1435: [(56, 75)],
    1436: [(4, 108)],
    1437: [(7, 150)],
    1438: [(27, 702)],
    1439: [(26, 442)],
    1440: [(28, 415), (58, 2897), (61, 431)],
    1441: [(30, 484)],
    1442: [(29, 460), (33, 467)],
    1443: [(37, 608), (38, 2408)],
    1444: [(31, 489), (41, 1116), (42, 1099)],
    1445: [(32, 513), (55, 496)],
    1446: [(39, 976), (40, 976)],
    1447: [(44, 1237), (64, 3137)],
    1448: [(48, 1997), (65, 1998)],
    1449: [(79, 541)],
    1450: [(49, 493), (69, 493)],
    1451: [(72, 3425), (73, 3425)],
    1452: [(52, 2255), (53, 2255)],
    1453: [(2, 1519)],
    1454: [(23, 1637)],
    1455: [(6, 1537)],
    1456: [(22, 1638)],
    1458: [(11, 1497)],
    2482: [(559, 16849), (3242, 16853)],
    2548: [(3203, 16743), (3276, 16724)],
}

# TaxiPathNode.PathID -> (NodeIndex, UiMapID, departure area ID) in sailing
# order. The Feralas ferry returns to the first dock at node 20.
DOCKS = {
    241: [(11, 1413, 392), (29, 1434, 35)],
    292: [(8, 1437, 150), (21, 1445, 513)],
    293: [(5, 1438, 702), (17, 1439, 442)],
    11167: [(7, 1437, 150), (20, 1424, 271), (34, 1439, 442)],
    303: [(1, 1444, 1116), (6, 1444, 1108)],
    11391: [(5, 1446, 977), (23, 2548, 16727)],
    11616: [(6, 1439, 442), (18, 1453, 17203)],
}

# Retail continent -> zone and city maps that can expose its boat POIs.
BOAT_MAPS = {
    12: [70, 10, 463, 1], 13: [56, 84, 210, 224, 217],
    113: [114, 117], 875: [1165, 862], 876: [1161, 895], 1978: [2022, 2239],
}

# World map positions taken at the road or pass, not the
# center of the two regions. The second map shares the same world location.
# (source map, destination map, x%, y%, equivalent Retail maps if unchanged)
CROSSINGS = [
    (1429, 1436, 20.2, 79.9, 37, 52),    # Westbrook bridge
    (1429, 1433, 94.0, 72.6, 37, 49),
    (1429, 1453, 32.2, 49.8, 37, 84),
    (1431, 1436, 8.0, 63.5, 47, 52),
    (1431, 1434, 44.6, 88.4, 47, 50),
    (1431, 1430, 88.3, 41.5, 47, 42),
    (1433, 1431, 14.2, 84.2, 49, 47),
    (1433, 1428, 47.0, 12.0, 49, 36),
    (1435, 1430, 7.8, 54.0, 51, 42),
    (1435, 1419, 33.3, 71.8, 51, 17),
    (1437, 1417, 51.1, 8.1, 56, 14),     # Thandol Span
    (1437, 1432, 50.3, 80.4, 56, 48),    # Dun Algaz
    (1432, 1426, 20.1, 63.3, 48, 27),    # South Gate Pass
    (1432, 1426, 18.3, 16.3, 48, 27),    # North Gate Pass
    (1426, 1455, 53.2, 35.1, 27, 87),
    (1432, 1418, 47.5, 89.0),
    (1418, 1427, 1.6, 62.5),
    (1427, 1428, 34.8, 84.6, 32, 36),    # Blackrock Mountain
    (1417, 1424, 20.1, 29.6, 14, 25),    # Thoradin's Wall
    (1424, 1416, 55.8, 20.2),
    (1424, 1425, 84.9, 32.8, 25, 26),
    (1421, 1424, 66.3, 79.7, 21, 25),
    (1421, 1420, 64.5, 9.0, 21, 18),
    (1420, 1422, 83.3, 68.6, 18, 22),
    (1422, 1423, 69.5, 50.7, 22, 23),
    (1422, 1416, 43.8, 86.8, 22, 25),
    (1411, 1413, 34.2, 42.2, 1, 10),     # Southfury bridge
    (1411, 1454, 45.5, 11.6, 1, 85),
    (1412, 1413, 69.8, 60.4),
    (1413, 1440, 48.2, 5.3, 10, 63),
    (1413, 1442, 35.5, 27.5, 10, 65),
    (1413, 1445, 49.8, 78.9, 199, 70),
    (1413, 1441, 44.2, 91.4),            # Great Lift
    (1439, 1440, 43.5, 94.2),
    (1440, 1447, 94.4, 47.2),
    (1440, 1448, 55.8, 28.1, 63, 77),
    (1443, 1442, 54.5, 4.1),
    (1443, 1444, 41.2, 90.6, 66, 69),
    (1444, 1441, 89.0, 41.4),
    (1441, 1446, 74.4, 94.3),
    (1449, 1446, 71.5, 76.0, 78, 71),
    (1449, 1451, 29.5, 22.4, 78, 81),
]

# Different approaches when a pass or tunnel extends beyond a map boundary.
APPROACH = {
    (1433, 1431): (94.4, 10.1), (1437, 1432): (24.8, 10.0),
    (1443, 1444): (45.5, 4.2),
}


def generate(folder, build):
    def records(table):
        with (folder / f"{build}-{table}.csv").open(encoding="utf-8-sig") as source:
            yield from csv.DictReader(source)

    def indexed(table):
        return {int(r["ID"]): r for r in records(table)}

    def assignments(version):
        with (folder / f"{version}-UiMapAssignment.csv").open(encoding="utf-8-sig") as source:
            return {int(r["UiMapID"]): r for r in csv.DictReader(source) if r["OrderIndex"] == "0"}

    def bounds(m):
        return (float(m[f"Region_{i}"]) for i in (0, 1, 3, 4))

    def location(m, x, y):
        x1, y1, x2, y2 = bounds(m)
        return x2-(x2-x1)*y/100, y2-(y2-y1)*x/100

    maps, classic = assignments(build), assignments(FOREVER)
    areas, pois = indexed("AreaTable"), indexed("AreaPOI")
    points, kinds = defaultdict(list), {}

    def add(key, kind, pos, area, extra=""):
        x1, y1, x2, y2 = bounds(maps[key])
        x, y = (y2-pos[1])/(y2-y1), (x2-pos[0])/(x2-x1)
        if not (0 < x < 1 and 0 < y < 1 and area in areas):
            raise ValueError((key, kind, x, y, area))
        record = f'{{ "{kind}", {x:.5f}, {y:.5f}, {area}{extra} }}'
        if record in points[key]:
            raise ValueError(record)
        points[key].append(record)

    def marker(key, kind, row, area, extra="", prefix="Pos"):
        if maps[key]["MapID"] != row["ContinentID"]:
            raise ValueError((key, row))
        add(key, kind, (float(row[prefix+"_0"]), float(row[prefix+"_1"])), area, extra)

    def zone(key):
        return int(maps[key]["AreaID"])

    for original, neighbor, x, y, *retail in CROSSINGS:
        if build == RETAIL and not retail:
            continue
        a, b = retail if build == RETAIL else (original, neighbor)
        if maps[a]["MapID"] != maps[b]["MapID"]:
            raise ValueError((a, b))
        pos = location(classic[original], x, y)
        add(a, "crossing", pos, zone(b), f", targetMap = {b}")
        if (original, neighbor) in APPROACH:
            pos = location(classic[neighbor], *APPROACH[original, neighbor])
        add(b, "crossing", pos, zone(a), f", targetMap = {a}")

    if build == FOREVER:
        nodes = indexed("TaxiNodes")
        for key, entries in FLIGHTS.items():
            for node, area in entries:
                r = nodes[node]
                faction = {1025: '"Alliance"', 1026: '"Horde"', 1027: "nil"}[int(r["Flags"])]
                if r["ConditionID"] != "0":
                    raise ValueError(node)
                extra = f", {faction}, {node}"
                marker(key, "flight", r, area, extra)
                marker(1414 if r["ContinentID"] == "1" else 1415, "flight", r, area, extra)
        stops = {(int(r["PathID"]), int(r["NodeIndex"])): r
                 for r in records("TaxiPathNode") if int(r["Delay"]) > 0}
        for path, route in DOCKS.items():
            layovers = sorted(step for p, step in stops if p == path and (p, step) != (303, 20))
            if [r[0] for r in route] != layovers or len(route) not in (2, 3):
                raise ValueError(f"Check layovers for path {path}")
            for i, (step, key, harbor) in enumerate(route):
                row = stops[path, step]
                continent = 1414 if row["ContinentID"] == "1" else 1415
                destinations = [area for _, _, area in route[i+1:] + route[:i]]
                extra = f", following = {destinations[1]}" if len(destinations) == 2 else ""
                marker(key, "boat", row, destinations[0], extra, "Loc")
                marker(continent, "boat", row, destinations[0], extra + f", harbor = {harbor}", "Loc")
        triggers = indexed("AreaTrigger")
        marker(1457, "portal", triggers[527], 702)
        marker(1438, "portal", triggers[542], 1657)
        for key, target, poi in [(1440, 1442, 1245), (1442, 1440, 1230),
                                 (1448, 1452, 1218), (1452, 1448, 1212)]:
            marker(key, "crossing", pois[poi], zone(target), f", targetMap = {target}")
    else:
        # Classify only reviewed travel POIs. Coordinates and availability
        # depend on current phase and faction, so leave those to the client.
        for ident, poi in pois.items():
            name = poi["Name_lang"]
            if name.startswith("Boat to "):
                kinds[ident] = "boat"
            elif name.startswith(("Portal to ", "Portals to ")) or name.endswith("Portal Room"):
                kinds[ident] = "portal"

    lines = ["        -- " + build]
    for key, records_for_map in sorted(points.items()):
        lines.append(f"        index[{key}] = {{")
        lines.extend("            " + r + "," for r in records_for_map)
        lines.append("        }")
    for ident, kind in sorted(kinds.items()):
        lines.append(f'        pois[{ident}] = "{kind}"')
    if build == RETAIL:
        for continent, children in BOAT_MAPS.items():
            lines.append(f"        docks[{continent}] = {{")
            x1, y1, x2, y2 = bounds(maps[continent])
            for child in children:
                if maps[child]["MapID"] != maps[continent]["MapID"]:
                    raise ValueError((continent, child))
                a, b, c, d = bounds(maps[child])
                left, top = (y2-d)/(y2-y1), (x2-c)/(x2-x1)
                w, h = (d-b)/(y2-y1), (c-a)/(x2-x1)
                lines.append(f"            {{ {child}, {left:.7f}, {top:.7f}, {w:.7f}, {h:.7f} }},")
            lines.append("        }")
    print(f"{build}: {sum(map(len, points.values()))} markers on {len(points)} maps, {len(kinds)} travel POIs")
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    text = """-- Generated by tools/map_travel.py. See docs/research/map-travel.md.
-- Points contain kind, normalized x/y, localized area ID, optional faction and taxi node ID.
-- Crossing targetMap is a UI map ID, separate from the area ID used for the name.
-- Retail dock rectangles contain the source map, left, top, width and height on the continent.
local _, M = ...
local index, pois, docks
function M.travelData()
    if index then return index, pois, docks end
    index, pois, docks = {}, {}, {}
    if WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT then
%s
    else
%s
    end
    return index, pois, docks
end
""" % (generate(args.folder, FOREVER), generate(args.folder, RETAIL))
    if args.check:
        if OUTPUT.read_text(encoding="utf-8") != text:
            raise SystemExit("Travel index differs from reviewed data")
    else:
        OUTPUT.write_text(text, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    main()
