local _, M = ...
if not WOW_PROJECT_CAMELOT or WOW_PROJECT_ID ~= WOW_PROJECT_CAMELOT then return end

-- Forever entrances by UI map. Normalized x and y, then the instance map IDs
-- reached there. The client supplies every name. Mark the place a player
-- walks to, on the map where it is used, never on a merely overlapping zone.
-- See docs/research/map-dungeons.md for sources, exceptions and omissions.
M.dungeons = {
    [1413] = { -- The Barrens
        { 0.45986, 0.36270, 43 }, -- Wailing Caverns, cave mouth
        { 0.42268, 0.89872, 47 }, -- Razorfen Kraul
        { 0.50909, 0.92883, 129 }, -- Razorfen Downs
    },
    [1416] = { -- Alterac Mountains
        { 0.08800, 0.59600, 2959 }, -- City of Dalaran, sewer gate
    },
    [1418] = { -- Badlands
        { 0.44228, 0.12207, 70 }, -- Uldaman, excavation
        { 0.65300, 0.43400, 70 }, -- Uldaman, rear entrance
    },
    [1420] = { -- Tirisfal Glades
        { 0.82600, 0.33800, 189 }, -- Scarlet Monastery, main door
        { 0.63180, 0.67510, 2999 }, -- Ruins of Lordaeron
    },
    [1421] = { -- Silverpine Forest
        { 0.44725, 0.67773, 33 }, -- Shadowfang Keep
    },
    [1422] = { -- Western Plaguelands
        { 0.69052, 0.72973, 289 }, -- Scholomance
    },
    [1423] = { -- Eastern Plaguelands
        { 0.26086, 0.10442, 329 }, -- Stratholme, main gate
        { 0.41600, 0.17100, 329 }, -- Stratholme, service entrance
    },
    [1426] = { -- Dun Morogh
        { 0.24300, 0.39800, 90 }, -- Gnomeregan, surface lift
    },
    [1427] = { -- Searing Gorge
        { 0.34800, 0.84600, 230, 229 }, -- Blackrock Mountain, north gate
    },
    [1428] = { -- Burning Steppes
        { 0.29400, 0.38300, 230, 229 }, -- Blackrock Mountain, south gate
    },
    [1434] = { -- Stranglethorn Vale
        { 0.21300, 0.27800, 2970 }, -- The Drowned City, underwater cave
    },
    [1435] = { -- Swamp of Sorrows
        { 0.69999, 0.52909, 109 }, -- Sunken Temple
    },
    [1436] = { -- Westfall
        { 0.42500, 0.71700, 36 }, -- Deadmines, Moonbrook
    },
    [1437] = { -- Wetlands
        { 0.47800, 0.56300, 2998 }, -- Excavation Site: Wetlands
    },
    [1440] = { -- Ashenvale
        { 0.14500, 0.14200, 48 }, -- Blackfathom Deeps, shoreline ruins
    },
    [1443] = { -- Desolace
        { 0.29102, 0.62870, 349 }, -- Maraudon, outer cave
    },
    [1444] = { -- Feralas
        { 0.64845, 0.30065, 429 }, -- Dire Maul, east
        { 0.62615, 0.24891, 429 }, -- Dire Maul, north
        { 0.60313, 0.31424, 429 }, -- Dire Maul, west
    },
    [1445] = { -- Dustwallow Marsh
        { 0.52903, 0.77714, 249 }, -- Onyxia's Lair
        { 0.75300, 0.14100, 2994 }, -- Alcaz Prison
    },
    [1446] = { -- Tanaris
        { 0.38732, 0.19904, 209 }, -- Zul'Farrak
    },
    [1447] = { -- Azshara
        { 0.38600, 0.33200, 2974 }, -- Blackmaw Hold, tunnel gate
    },
    [1449] = { -- Un'Goro Crater
        { 0.48100, 0.06100, 3001 }, -- The Shaper's Terrace
    },
    [1452] = { -- Winterspring
        { 0.49800, 0.47100, 3052 }, -- The Barrow Deeps
    },
    [1453] = { -- Stormwind City
        { 0.52400, 0.70000, 34 }, -- The Stockade, canal door
    },
    [1454] = { -- Orgrimmar
        { 0.52957, 0.48868, 389 }, -- Ragefire Chasm
    },
    [1455] = { -- Ironforge
        { 0.43500, 0.52000, 3065 }, -- The Hall of Thanes, throne room passage
    },
    [1458] = { -- Undercity
        { 0.72400, 0.11600, 2999 }, -- Ruins of Lordaeron
    },
    [2482] = { -- Mount Hyjal
        { 0.70100, 0.62000, 3052 }, -- The Barrow Deeps
        { 0.89800, 0.32700, 2981 }, -- Hyjal Summit
    },
    [2548] = { -- Riverglades
        { 0.37500, 0.37300, 3039 }, -- Krol'dok Stronghold, west cave
    },
}
