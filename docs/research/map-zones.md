# Zone levels and fishing skill on WoW Forever

The [zone index](../../EkoMaps/ZoneData.lua) has a level range for 42 zones and a fishing skill for 43 zones and cities. Reviewed on 25 December 2026 against Forever 1.60.1.71619. The exports of 1.60.1.71542 give the same result.

## Why Forever only

Both clients ship the same [AreaLabelDataProvider](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_SharedMapDataProviders/AreaLabelDataProvider.lua). Its label shows a zone's name with the range from `C_Map.GetMapLevels`. That works on Retail, so EkoMaps adds nothing there. Retail also has no fixed fishing skill per zone.

On Forever, every row in [UiMap](https://wago.tools/db2/UiMap?build=1.60.1.71619) has `ContentTuningID` 0. Addon authors report that the call returns 0 there, so the label shows no range. This has not been confirmed in the client. If a later build returns a real range, EkoMaps leaves its own levels out for that zone and keeps the fishing skill. Retire the levels once every zone has one.

## Levels

Every number comes from Blizzard's client data. Nothing is estimated.

1. Take the zone's area from UiMapAssignment. Collect `ExplorationLevel` above 0 from that area and everything below it in [AreaTable](https://wago.tools/db2/AreaTable?build=1.60.1.71619).
2. Look up the zone in category 116 of [GroupFinderActivity](https://wago.tools/db2/GroupFinderActivity?build=1.60.1.71619). `MinLevel` and `MaxLevelSuggestion` form a deliberately wide window. Names match, except that The Hinterlands is listed as Hinterlands. Drop every tag outside the window.
3. Drop a single highest tag that is more than 5 levels above the next one.
4. Use the lowest and highest remaining tag. A zone whose window starts at 1 starts at 1, because its starting area has no tag.
5. With a window and no tags, use the window. This applies to Mount Hyjal only.
6. With tags and no window, use the tags. This applies to Deadwind Pass only. Cities and Moonglade have one tag value that says nothing about their level, so they get none.
7. With neither, show no level. This applies to Shen'dralas.

### Dropped tags

Most of these are dungeon entrances, elite spots or places reached from another zone.

| Zone | Place | Tag | Rule |
| --- | --- | --- | --- |
| The Barrens | Razorfen Downs | 33 | Outside 8–30 |
| Alterac Mountains | The Uplands | 27 | Outside 28–44 |
| Blasted Lands | The Dark Portal | 63 | Outside 43–60 |
| Western Plaguelands | The Writhing Haunt | 46 | Outside 48–60 |
| The Hinterlands | Martsirt | 56 | Outside 38–54 |
| Dun Morogh | Ironforge Submarine Facility | 56 | Outside 1–14 |
| Duskwood | The Darkened Bank | 10 | Outside 18–34 |
| Thousand Needles | Scalding Ridge | 6 | Outside 23–40 |
| Feralas | Dream Bough, Oneiros | 60 | Outside 38–54 |
| Dustwallow Marsh | Alcaz Island | 61 | Outside 33–50 |
| Azshara | The Ruined Reaches | 42 | Outside 43–60 |
| Searing Gorge | The Sea of Cinders | 56 | 8 above the next tag |
| Stranglethorn Vale | Jaguero Isle | 50 | 6 above the next tag |

## Fishing skill

The server keeps these values and the client has no copy. **They come from the original game. Forever may differ.** The beta stopped at level 30, so nobody has confirmed the higher tiers there.

The first number is the lowest skill that catches anything. The second is the skill at which no fish gets away. The skill includes bonuses from poles and lures.

| Source | What it lists |
| --- | --- |
| [neverFF](https://www.neverff.com/wow-forever/professions/fishing) | All 43 zones and cities, taken from a database of the original game |
| [ByteTavern](https://bytetavern.com/wow-forever-fishing-guide/) | The tiers up to 205 and 300 from Blizzard Watch's Classic list, which is based on El's Extreme Anglin' |
| [AzerothCore](https://github.com/azerothcore/azerothcore-wotlk), table `skill_fishing_base_level` | A cross-check by area ID. Its base value plus 95 gives the second number. The bases -70 and -20 mean a start at 1. |

All three agree on every zone up to 205 and 300. For Burning Steppes, Deadwind Pass, Eastern Plaguelands, Silithus and Winterspring, ByteTavern has no entry and the other two agree. None of them lists Badlands, Blasted Lands or Searing Gorge. Nobody has published values for Zephras Isle, Riverglades, Shen'dralas or Mount Hyjal. Leave these seven out until a source appears.

Some spots need more than the rest of their zone. AzerothCore has 205 for Jaguero Isle in Stranglethorn Vale and 330 for parts of Feralas and Azshara. The index has one value per zone and leaves these out.

## Result

| Map | Zone | Level | Fishing skill to start / to catch every fish |
| --- | --- | --- | --- |
| 1411 | Durotar | 1–10 | 1 / 25 |
| 1412 | Mulgore | 1–10 | 1 / 25 |
| 1413 | The Barrens | 10–25 | 1 / 75 |
| 1416 | Alterac Mountains | 30–39 | 130 / 225 |
| 1417 | Arathi Highlands | 30–40 | 130 / 225 |
| 1418 | Badlands | 36–45 | unknown |
| 1419 | Blasted Lands | 46–55 | unknown |
| 1420 | Tirisfal Glades | 1–12 | 1 / 25 |
| 1421 | Silverpine Forest | 10–20 | 1 / 75 |
| 1422 | Western Plaguelands | 50–57 | 205 / 300 |
| 1423 | Eastern Plaguelands | 54–59 | 330 / 425 |
| 1424 | Hillsbrad Foothills | 20–31 | 55 / 150 |
| 1425 | The Hinterlands | 41–49 | 205 / 300 |
| 1426 | Dun Morogh | 1–12 | 1 / 25 |
| 1427 | Searing Gorge | 43–48 | unknown |
| 1428 | Burning Steppes | 50–59 | 330 / 425 |
| 1429 | Elwynn Forest | 1–10 | 1 / 25 |
| 1430 | Deadwind Pass | 50–60 | 330 / 425 |
| 1431 | Duskwood | 19–30 | 55 / 150 |
| 1432 | Loch Modan | 10–18 | 1 / 75 |
| 1433 | Redridge Mountains | 15–25 | 55 / 150 |
| 1434 | Stranglethorn Vale | 30–44 | 130 / 225 |
| 1435 | Swamp of Sorrows | 36–43 | 130 / 225 |
| 1436 | Westfall | 9–18 | 1 / 75 |
| 1437 | Wetlands | 20–30 | 55 / 150 |
| 1438 | Teldrassil | 1–11 | 1 / 25 |
| 1439 | Darkshore | 11–19 | 1 / 75 |
| 1440 | Ashenvale | 19–30 | 55 / 150 |
| 1441 | Thousand Needles | 24–35 | 130 / 225 |
| 1442 | Stonetalon Mountains | 15–25 | 55 / 150 |
| 1443 | Desolace | 30–39 | 130 / 225 |
| 1444 | Feralas | 41–49 | 205 / 300 |
| 1445 | Dustwallow Marsh | 36–43 | 130 / 225 |
| 1446 | Tanaris | 40–50 | 205 / 300 |
| 1447 | Azshara | 45–55 | 205 / 300 |
| 1448 | Felwood | 47–54 | 205 / 300 |
| 1449 | Un'Goro Crater | 48–55 | 205 / 300 |
| 1450 | Moonglade | none | 205 / 300 |
| 1451 | Silithus | 55–59 | 330 / 425 |
| 1452 | Winterspring | 55–60 | 330 / 425 |
| 1453 | Stormwind City | none | 1 / 75 |
| 1454 | Orgrimmar | none | 1 / 75 |
| 1455 | Ironforge | none | 1 / 75 |
| 1456 | Thunder Bluff | none | 1 / 75 |
| 1457 | Darnassus | none | 1 / 75 |
| 1458 | Undercity | none | 1 / 75 |
| 2482 | Mount Hyjal | 55–60 | unknown |
| 2521 | Zephras Isle | 1–12 | unknown |
| 2548 | Riverglades | 36–44 | unknown |
| 2652 | Shen'dralas | unknown | unknown |

Left out:

- **Continents, battlegrounds and Darkspear Islands.** They are not ordinary zones.
- **Map 2665, a second Zephras Isle.** It covers the same ground as 2521 but has no area in UiMapAssignment. It is unknown whether a player ever sees it.

## Regenerating

Export UiMap, UiMapAssignment, AreaTable and GroupFinderActivity from [Wago](https://wago.tools/db2/UiMap?build=1.60.1.71619) as `<build>-<table>.csv` into one folder outside the repository. Then run:

```sh
python3 tools/map_zones.py FOLDER --check
python3 tools/map_zones.py FOLDER --check --build 1.60.1.71542
```

The first command compares the shipped file with the reviewed build. The second checks another build against it. If a build differs, review the change, update `BUILD` in the [generator](../../tools/map_zones.py) and run it without `--check`. It prints every dropped tag. A new, renamed or repeated zone stops it until the fishing table has been reviewed. Then run the [readout](../../tests/maps/zones.lua) and [data tests](../../tests/maps/zone_data.lua).
