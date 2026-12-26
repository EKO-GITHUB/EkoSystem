"""Rebuild EkoMaps' terrain index from two sets of offline DB2 CSVs. See docs/research/map-art.md."""
import argparse
import csv
from collections import defaultdict
from pathlib import Path

FOREVER = "1.60.1.71542"
RETAIL = "12.1.7.71535"
TILE = 256
# Reviewed achievement exceptions. For each art ID: achievement and a list
# of (criterion, WorldMapOverlay asset, fallback X and Y in percent).
OBJECTIVES = {
    FOREVER: {
        2126: (768, [(1045, 228, 61.9, 66.0)]),
        2151: (627, [(519, 1041, 52.5, 36.7)]),
        2153: (776, [(1149, 121, 23.6, 30.7)]),
        2160: (781, [(1222, 527, 51.3, 17.6)]),
        2168: (852, [(1434, 850, 38.9, 29.3)]),
        2173: (850, [(1363, 663, 35.7, 30), (1364, 664, 43.3, 51.9), (1396, 665, 39.5, 64.3),
                     (1361, 661, 68.1, 51), (1362, 662, 56.7, 31.9), (1397, 666, 50.3, 79.5)]),
        2175: (855, [(1464, 701, 55, 56.8)]),
        2180: (842, [(1308, 85, 34, 55.4)]),
        2185: (857, [(1480, 1007, 58.2, 85.6)]),
    },
    RETAIL: {
        37: (775, [(1138, 2729, 79.9, 45.9)]),
        81: (852, [(1439, 3016, 67.3, 76.1), (1442, 858, 57.6, 93.3)]),
        114: (843, [(1780, 1326, 37.7, 28), (1781, 1327, 45.4, 53.1)]),
        127: (868, [(1791, 1456, 41.5, 38.4), (1794, 1459, 62.6, 48.9),
                    (1792, 1457, 53.5, 48.9), (1793, 1458, 62.6, 30.9), (1795, 1460, 53.5, 63.9)]),
        212: (4864, [(13780, 2692, 61.5, 58.2)]),
        388: (6969, [(22138, 3450, 75.5, 24.7)]),
        1306: (14306, [(48556, 4278, 75.8, 67.7), (48557, 4277, 78.2, 37.5),
                       (48559, 4275, 66.9, 61.5), (48560, 4274, 65.2, 30.4),
                       (48561, 4273, 59.8, 36.6), (48562, 4272, 51.5, 81),
                       (48563, 4271, 43.8, 66.8), (48565, 4269, 49.2, 50.8),
                       (48567, 4267, 39.7, 80.1), (48568, 4266, 27.8, 35.7),
                       (48569, 4265, 43.2, 50.8), (48571, 4263, 42.1, 32.1), (48573, 4261, 32, 21.5),
                       (48558, 4276, 60.4, 77.5), (48564, 4270, 46.2, 59.7),
                       (48566, 4268, 55.1, 37.5), (48570, 4264, 42.7, 41.9), (48572, 4262, 22.5, 51.7)]),
        1781: (17534, [(58512, 4811, 34.8, 58.9), (58515, 4814, 42.8, 35.8)]),
        1923: (42740, [(106262, 4930, 74.0, 32.6), (106269, 4937, 49.4, 37.4), (106267, 4935, 64.3, 82.8)]),
    },
}


# Reviewed Forever error in Eastern Plaguelands. The client shows each of
# these two areas with the image of the other. For each overlay: its area and
# a position inside that area's terrain cells in percent.
CROSSED_ART = 2134
CROSSED = {5066: (2623, 46.0, 57.2), 5069: (2622, 65.4, 52.5)}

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

def exploration_criteria(folder, build):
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


def legacy_keys(art, rows, criteria):
    """Match normal images by every unlock ID, reviewed exceptions by exact asset."""
    achievements = {key[0] for key, _, _ in criteria}
    if len(achievements) > 1 or not achievements and art != 2031:
        raise ValueError(f"review Forever achievements for art {art}")
    pairs = []
    for areas, tile, asset in rows:
        matches = [(key[1], key[2]) for key, first, ids in criteria if areas & ids
                   and (asset == key[2] if asset else tile == first or areas <= ids)]
        if len(matches) > 1 or asset and not matches:
            raise ValueError(f"review Forever objectives for art {art}, areas {areas}")
        pairs.append(matches[0] if matches else (0, 0))
    if sorted(p for p in pairs if p[0]) != sorted(key[1:] for key, _, _ in criteria):
        raise ValueError(f"review missing or duplicate Forever objectives for art {art}")
    keys = ", ".join(f"{criterion}, {asset}" for criterion, asset in pairs)
    return f"        legacy(art[{art}], {next(iter(achievements), 'nil')}, {{ {keys} }})"


def objectives(folder, build):
    """Use the achievement assets' actual area IDs, even without an image."""
    with (folder / f"{build}-WorldMapOverlay.csv").open(encoding="utf-8-sig", newline="") as src:
        overlays = {int(row["ID"]): row for row in csv.DictReader(src)}
    for art, (achievement, entries) in OBJECTIVES[build].items():
        for criterion, asset, x, y in entries:
            row = overlays[asset]
            ids = [int(row[f"AreaID_{i}"]) for i in range(4) if int(row[f"AreaID_{i}"]) > 0]
            if not ids or build == RETAIL and int(row["UiMapArtID"]) != art:
                raise ValueError(f"{build}: review exploration objective {criterion}")
            yield art, achievement, criterion, asset, ids, x, y


def empty_overlays(folder, build):
    """Only these reviewed objectives may have an empty texture group."""
    assets = {asset for _, rows in OBJECTIVES[build].values() for _, asset, _, _ in rows}
    if build == FOREVER:
        # Current Zul'Gurub overlay. Its achievement refers to legacy art.
        assets = {5252}
    with (folder / f"{build}-WorldMapOverlayTile.csv").open(encoding="utf-8-sig", newline="") as src:
        assets.difference_update(int(r["WorldMapOverlayID"]) for r in csv.DictReader(src))
    result = defaultdict(set)
    with (folder / f"{build}-WorldMapOverlay.csv").open(encoding="utf-8-sig", newline="") as src:
        for r in csv.DictReader(src):
            if int(r["ID"]) in assets:
                rect = tuple(int(r[key]) for key in ("OffsetX", "OffsetY", "TextureWidth", "TextureHeight"))
                result[int(r["UiMapArtID"])].add(rect)
    return result


def index(folder, build):
    def records(name):
        with (folder / f"{build}-{name}.csv").open(encoding="utf-8-sig", newline="") as src:
            for row in csv.DictReader(src):
                yield {k: int(v) for k, v in row.items() if v.lstrip("-").isdigit()}

    # Only normal world zones. One map can have multiple phased art IDs.
    zones = {r["ID"] for r in records("UiMap") if r["System"] == 0 and r["Type"] == 3}
    art_ids = {r["UiMapArtID"] for r in records("UiMapXMapArt") if r["UiMapID"] in zones}
    layers = defaultdict(list)
    for r in records("UiMapArtStyleLayer"):
        layers[r["UiMapArtStyleID"]].append(r)
    sizes = {}
    for art in records("UiMapArt"):
        style = layers[art["UiMapArtStyleID"]]
        if art["ID"] in art_ids and len(style) == 1:
            layer = style[0]
            if layer["LayerIndex"] == 0 and layer["TileWidth"] == layer["TileHeight"] == TILE:
                sizes[art["ID"]] = layer["LayerWidth"], layer["LayerHeight"]

    tiles = defaultdict(dict)
    for tile in records("WorldMapOverlayTile"):
        if tile["LayerIndex"] == 0:
            at = tile["RowIndex"], tile["ColIndex"]
            group = tiles[tile["WorldMapOverlayID"]]
            if at in group:
                raise ValueError(f"{build}: duplicate tile in {tile['WorldMapOverlayID']}")
            group[at] = tile["FileDataID"]

    result = defaultdict(dict)
    hits = defaultdict(set)
    areas = defaultdict(list)
    for region in records("WorldMapOverlay"):
        art = region["UiMapArtID"]
        # Exclude hover-only, conditional and non-geographic artwork.
        if (art not in sizes or not region["AreaID_0"] or region["PlayerConditionID"]
                or region["Flags"] not in (0, 4)):
            continue
        x, y = region["OffsetX"], region["OffsetY"]
        w, h = region["TextureWidth"], region["TextureHeight"]
        if x < 0 or y < 0 or w <= 0 or h <= 0 or x+w > sizes[art][0] or y+h > sizes[art][1]:
            continue
        files = tiles[region["ID"]]
        ids = [files.get((dy // TILE, dx // TILE), 0)
               for dy in range(0, h, TILE) for dx in range(0, w, TILE)]
        if len(files) != len(ids) or min(ids) <= 0:
            continue
        # Several area records can point at exactly the same image.
        if result[art].setdefault((x, y, w, h), ids) != ids:
            raise ValueError(f"{build}: ambiguous region in art {art}")
        # Preserve source order for the display name. Several subareas
        # (or several rows) can unlock the same exploration image.
        names = areas[art, ids[0]]
        if build == FOREVER and region["ID"] == 5354:
            # The image points to Timbermaw Hold in Felwood. Use the actual
            # Azshara area for cells and retain the image for gray previews.
            if art != 2168 or region["AreaID_0"] != 1769:
                raise ValueError("Review the Forever Azshara overlay")
            region["AreaID_0"] = 1216
        if build == FOREVER and region["ID"] in CROSSED:
            # Keep each image with the area it depicts. A corrected export
            # must fail here, so that the exception gets removed.
            if art != CROSSED_ART or region["AreaID_0"] != CROSSED[region["ID"]][0]:
                raise ValueError("Review the crossed Forever images in Eastern Plaguelands")
            region["AreaID_0"], = (area for key, (area, _, _) in CROSSED.items() if key != region["ID"])
        for i in range(4):
            area = region[f"AreaID_{i}"]
            if area > 0 and area not in names:
                names.append(area)
        left, right = region["HitRectLeft"], region["HitRectRight"]
        top, bottom = region["HitRectTop"], region["HitRectBottom"]
        if x <= left < right <= x+w and y <= top < bottom <= y+h:
            hits[art, ids[0]].add(((left+right)/2, (top+bottom)/2))

    for art, regions in sorted(result.items()):
        if len({ids[0] for ids in regions.values()}) != len(regions):
            raise ValueError(f"{build}: ambiguous first tile in art {art}")
        centers = {}
        for (x, y, w, h), ids in regions.items():
            points = hits[art, ids[0]] or {(x+w/2, y+h/2)}
            centers[ids[0]] = tuple(sum(axis)/len(points) for axis in zip(*points))
        if len(set(centers.values())) != len(regions):
            raise ValueError(f"{build}: duplicate region center in art {art}")
        yield art, sizes[art], sorted(regions.items()), centers, areas


def generate(folder):
    lines = [
        "-- Generated by tools/map_art.py. Geometry and client file, area and achievement IDs.",
        "-- Each region has x, y, width, height, then file IDs from left to right, top to bottom.",
        "-- cx and cy locate the center of the hit area, falling back to the image center.",
        "-- ids are area IDs for localized names, with the primary area first.",
        "local _, M = ...",
        "",
        "-- A small square marks a place whose terrain cells are unavailable.",
        "local function square(art, x, y)",
        "    local size = 10*art.width/1002",
        "    return { x=x*art.width/100-size/2, y=y*art.height/100-size/2, w=size, h=size }",
        "end",
        "",
        "-- An objective can share a preview image or have only discovery cells.",
        "local function objective(art, index, achievement, criterion, asset, ids, x, y)",
        "    local box = square(art, x, y)",
        "    if not index then",
        "        index = #art+1",
        "        art[index] = { box.x, box.y, box.w, box.h, cx=box.x+box.w/2, cy=box.y+box.h/2 }",
        "    end",
        "    local row = art[index]",
        "    row.ids = ids",
        "    row.index, row.achievement, row.criterion, row.asset = index, achievement, criterion, asset",
        "    row.fallback = box",
        "    art.objectives = art.objectives or {}",
        "    art.objectives[#art.objectives+1] = row",
        "end",
        "",
        "-- The client shows each of these areas with the image of the other. The rows",
        "-- pair every area with its own image. reveal is the file that reports it.",
        "local function crossed(art, i, ix, iy, j, jx, jy)",
        "    local a, b = art[i], art[j]",
        "    a.index, a.reveal, a.fallback = i, b[5], square(art, ix, iy)",
        "    b.index, b.reveal, b.fallback = j, a[5], square(art, jx, jy)",
        "    art.crossed = { a, b }",
        "end",
        "",
        "-- Forever criterion and asset pairs follow the discovery rows. Zero means map only.",
        "local function legacy(art, achievement, keys)",
        "    art.legacy, art.criteria, art.assets = achievement, {}, {}",
        "    for i, area in ipairs(art) do",
        "        local criterion, asset = keys[2*i-1], keys[2*i]",
        "        if criterion == 0 then area.optional = true",
        "        else art.criteria[criterion], art.assets[asset] = area, area end",
        "    end",
        "end",
        "",
        "-- Build the zone tables only when a player first requests terrain.",
        "local art",
        "function M.terrainIndex()",
        "    if art then return art end",
        "    art = {}",
        "    if WOW_PROJECT_CAMELOT and WOW_PROJECT_ID == WOW_PROJECT_CAMELOT then",
    ]
    legacy = defaultdict(list)
    for art, key, tile, ids in exploration_criteria(folder, FOREVER):
        legacy[art].append((key, tile, ids))
    for build in (FOREVER, RETAIL):
        if build == RETAIL:
            lines.append("    else")
        lines.append(f"        -- {build}")
        extra = defaultdict(list)
        for art, *entry in objectives(folder, build):
            extra[art].append(entry)
        empty = empty_overlays(folder, build)
        for art, (width, height), regions, centers, areas in index(folder, build):
            lines.append(f"        art[{art}] = {{ width = {width}, height = {height},")
            for rect, ids in regions:
                row = ", ".join(map(str, (*rect, *ids)))
                cx, cy = centers[ids[0]]
                names = ", ".join(map(str, areas[art, ids[0]]))
                lines.append(f"            {{ {row}, cx = {cx:g}, cy = {cy:g}, ids = {{ {names} }} }},")
            lines.append("        }")
            # Several distinct criteria can share one image. Retain the
            # texture once, with separate discovery cells for every objective.
            # Quel'Danas overlay 1454 is itself required by criterion 1789.
            # Keep it separate from Dawnstar Village and Greengill Coast.
            rows = [(set(areas[art, files[0]]), files[0], None) for _, files in regions]
            claimed = {i for i, (_, files) in enumerate(regions, 1)
                       if build == RETAIL and art == 127 and files[0] == 272721}
            for achievement, criterion, asset, ids, px, py in extra.pop(art, []):
                matches = [i for i, (_, files) in enumerate(regions, 1) if ids[0] in areas[art, files[0]]]
                if len(matches) > 1:
                    raise ValueError(f"{build}: review ambiguous image for objective {criterion}")
                pos = matches[0] if matches and matches[0] not in claimed else "nil"
                claimed.update(matches)
                if pos == "nil":
                    rows.append((set(ids), None, asset))
                else:
                    rows[pos-1] = (set(ids), rows[pos-1][1], asset)
                names = "{ " + ", ".join(map(str, ids)) + " }"
                lines.append(f"        objective(art[{art}], {pos}, {achievement}, {criterion},"
                             f" {asset}, {names}, {px:g}, {py:g})")
                if build == FOREVER and art == 2168:
                    lines.append(f"        art[{art}][{pos}].previewOnly = true")
            if build == FOREVER:
                lines.append(legacy_keys(art, rows, legacy[art]))
                if art == CROSSED_ART:
                    at = {areas[art, files[0]][0]: i for i, (_, files) in enumerate(regions, 1)}
                    if any(area not in at for area, _, _ in CROSSED.values()):
                        raise ValueError("Review the crossed Forever images in Eastern Plaguelands")
                    pairs = ", ".join(f"{at[area]}, {x:g}, {y:g}" for area, x, y in CROSSED.values())
                    lines.append(f"        crossed(art[{art}], {pairs})")
            if art in empty:
                rects = ", ".join("{ " + ", ".join(map(str, rect)) + " }" for rect in sorted(empty[art]))
                lines.append(f"        art[{art}].emptyOverlays = {{ {rects} }}")
        if extra:
            raise ValueError(f"{build}: missing zone art for objectives {sorted(extra)}")
    return "\n".join([*lines, "    end", "    return art", "end", ""])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, help="directory of <build>-<table>.csv exports")
    parser.add_argument("--check", action="store_true", help="compare with the committed index")
    args = parser.parse_args()
    output = Path(__file__).resolve().parents[1] / "EkoMaps" / "MapArt.lua"
    data = generate(args.folder)
    if args.check:
        if data != output.read_text(encoding="utf-8"):
            raise SystemExit("MapArt.lua differs from the generated index")
    else:
        output.write_text(data, encoding="utf-8", newline="\n")
