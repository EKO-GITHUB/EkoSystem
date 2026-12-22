# Dungeon and raid entrances on WoW Forever

The [entrance index](../../EkoMaps/Dungeons.lua) has 37 markers on 28 zone and city maps. Reviewed on 22 December 2026 against Forever 1.60.1.71542. Each record holds a normalized position and one or more instance map IDs. A marker shows where to go. It does not check level, faction, keys, attunement or whether a group can enter.

## Why Forever only

Both clients ship the same [DungeonEntranceDataProvider](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_SharedMapDataProviders/DungeonEntranceDataProvider.lua). It draws native pins from `C_EncounterJournal.GetDungeonEntrancesForMap` while the `showDungeonEntrancesOnMap` filter is on. A second set on Retail would duplicate them, so EkoMaps leaves Retail alone.

Wago has 203 rows in [JournalInstanceEntrance](https://wago.tools/db2/JournalInstanceEntrance?build=12.1.7.71586) for Retail. For the Forever build it reports that JournalInstanceEntrance and JournalInstance do not exist. Leatrix Maps, DungeonJournal and Questie each carry their own Forever positions. This strongly suggests that the native call returns nothing on Forever. It has not been confirmed in the client. If a later build adds entrances, retire this layer or limit it to the missing ones.

## Names

`GetRealZoneText(instanceMapID)` returns the client's localized name for a row in [Map](https://wago.tools/db2/Map?build=1.60.1.71542). The generated ZoneScript declarations agree on both clients and take an optional map ID. Always pass an ID, since the call without one returns the player's current zone. Skip a missing, empty, restricted or malformed name. The three Dire Maul wings share map 429 and both Stratholme gates share 329, so those markers share a name. Lower and Upper Blackrock Spire share map 229.

## Choosing a position

1. Use Blizzard's record when it is at the way in from the open world. `Map.Corpse` gives the ghost's entrance to an instance. AreaPOI marks some entrances directly. Retail's JournalInstanceEntrance shares world coordinates with the two old continents. Project onto the zone with UiMapAssignment as in the [travel index](map-travel.md#coordinate-checks).
2. When Blizzard's record is the portal deep inside a cave or building, use the outer entrance. Require at least two sources within 1.5 map units.
3. Forever resized several zone maps. Older Classic percentages can point to the wrong place, for example in Stormwind and the Eastern Plaguelands. Use only positions given for a Forever map or projected from world coordinates.
4. Mark only the map where a player uses the entrance. A zone rectangle that merely overlaps is not a second entrance. Blackrock Mountain has a gate in each of its zones. The Ruins of Lordaeron sit above the Undercity and appear on both the city map and Tirisfal Glades.

The installed addons served only to cross-check single positions. No table, text, name or code was copied from them. Several public guides may repeat one original observation, so agreement between them is weaker evidence than a Blizzard record.

## Entrances

### From Blizzard records

| Map | Entrance | Position | Record |
| --- | --- | --- | --- |
| 1413 The Barrens | Wailing Caverns | 46.0, 36.3 | AreaPOI 1068, cave mouth. The portal is at 47.7, 35.0. |
| 1413 The Barrens | Razorfen Kraul | 42.3, 89.9 | Map 47 |
| 1413 The Barrens | Razorfen Downs | 50.9, 92.9 | Map 129 |
| 1418 Badlands | Uldaman | 44.2, 12.2 | AreaPOI 1027, excavation. The portal is at 35.2, 10.3. |
| 1421 Silverpine Forest | Shadowfang Keep | 44.7, 67.8 | Map 33 |
| 1422 Western Plaguelands | Scholomance | 69.1, 73.0 | Map 289 |
| 1423 Eastern Plaguelands | Stratholme, main gate | 26.1, 10.4 | Map 329 |
| 1435 Swamp of Sorrows | Sunken Temple | 70.0, 52.9 | AreaPOI 1013. The portal is at 77.3, 35.9. |
| 1443 Desolace | Maraudon | 29.1, 62.9 | Map 349, outer cave. The two inner portals are further in. |
| 1444 Feralas | Dire Maul, east | 64.8, 30.1 | Retail JournalInstanceEntrance |
| 1444 Feralas | Dire Maul, north | 62.6, 24.9 | Retail JournalInstanceEntrance |
| 1444 Feralas | Dire Maul, west | 60.3, 31.4 | Retail JournalInstanceEntrance |
| 1445 Dustwallow Marsh | Onyxia's Lair | 52.9, 77.7 | Map 249, beside AreaTrigger 2848 |
| 1446 Tanaris | Zul'Farrak | 38.7, 19.9 | Map 209 |
| 1454 Orgrimmar | Ragefire Chasm | 53.0, 48.9 | Map 389 |

The Forever pages of [mmonster](https://mmonster.co/wow-forever/guides/dungeons) also list Forever positions within one unit for the three Dire Maul doors, Maraudon, Uldaman, Shadowfang Keep, Scholomance, both Razorfen dungeons, Zul'Farrak, Ragefire Chasm and the Stratholme main gate.

### From reported positions

| Map | Entrance | Position | Agreement |
| --- | --- | --- | --- |
| 1416 Alterac Mountains | City of Dalaran | 8.8, 59.6 | Sewer gate in [ByteTavern](https://bytetavern.com/wow-forever-new-dungeon-locations/) and mmonster. Leatrix Maps is within 0.5. |
| 1418 Badlands | Uldaman, rear | 65.3, 43.4 | Between mmonster at 65.5, 43.3 and Questie at 65.2, 43.5 |
| 1420 Tirisfal Glades | Scarlet Monastery | 82.6, 33.8 | Outer door in three addons and, rounded, [Wowhead](https://www.wowhead.com/guide/dungeon-and-raid-entrances-8974). Blizzard's 85.1, 31.4 is the hall with all four portals. |
| 1420 Tirisfal Glades | Ruins of Lordaeron | 63.2, 67.5 | Projected from the Undercity position. mmonster gives 63.1, 67.5. |
| 1423 Eastern Plaguelands | Stratholme, service entrance | 41.6, 17.1 | mmonster at 41.9, 15.8 and Questie at 41.5, 17.7. Leatrix Maps at 43.6, 19.5 is the approach. |
| 1426 Dun Morogh | Gnomeregan | 24.3, 39.8 | Surface lift. mmonster gives 24.0, 40.0. Blizzard's 17.7, 39.2 is underground. |
| 1427 Searing Gorge | Blackrock Mountain, north | 34.8, 84.6 | The [reviewed zone crossing](map-travel.md#sources-and-reproduction). AlmostGaming gives 35.2, 84.2 and Leatrix Maps 34.8, 85.3. Blizzard's 27.1, 72.5 and 40.8, 95.6 are the portals inside. |
| 1428 Burning Steppes | Blackrock Mountain, south | 29.4, 38.3 | [Warcraft Maps](https://warcraftmaps.com/answers/where-is-blackrock-depths), Leatrix Maps and Questie |
| 1434 Stranglethorn Vale | The Drowned City | 21.3, 27.8 | ByteTavern. mmonster gives 21.4, 27.9. |
| 1436 Westfall | Deadmines | 42.5, 71.7 | Moonbrook. [AlmostGaming](https://www.almostgaming.com/forever/dungeon-entrance-locations/) gives 42.4, 70.4 and Wowhead 42, 71. Blizzard's 38.2, 77.5 is underground. |
| 1437 Wetlands | Excavation Site: Wetlands | 47.8, 56.3 | mmonster and AlmostGaming. ByteTavern gives 47.9, 56.5. |
| 1440 Ashenvale | Blackfathom Deeps | 14.5, 14.2 | Shoreline ruins. mmonster gives 14.5, 14.6 and Wowhead 14, 15. Blizzard's 16.5, 11.0 is underwater inside. |
| 1445 Dustwallow Marsh | Alcaz Prison | 75.3, 14.1 | ByteTavern. mmonster gives 75.5, 13.7. |
| 1447 Azshara | Blackmaw Hold | 38.6, 33.2 | Tunnel gate in ByteTavern. mmonster gives 38.7, 33.4. The portal is near 35, 23.5. |
| 1449 Un'Goro Crater | The Shaper's Terrace | 48.1, 6.1 | ByteTavern and mmonster. AlmostGaming's 53, 7 disagrees. |
| 1452 Winterspring | The Barrow Deeps | 49.8, 47.1 | [WoW Campfire](https://wowcampfire.com/articles/barrow-deeps-hyjal-summit-onyxias-lair-entrance-waypoints) at 49.8, 47.0 and [ByteTavern](https://bytetavern.com/wow-forever-barrow-deeps-raid-guide/) at 49.8, 47.2 |
| 1453 Stormwind City | The Stockade | 52.4, 70.0 | Canal door in three addons. mmonster puts the warden at the door at 51.6, 69.4. Blizzard's 50.4, 66.2 is inside. |
| 1455 Ironforge | The Hall of Thanes | 43.5, 52.0 | Passage beside the throne room in ByteTavern, mmonster and [GamingCy](https://gamingcy.com/blog/wow-forever-map). The portal below is near 27.8, 47.9. |
| 1458 Undercity | Ruins of Lordaeron | 72.4, 11.6 | ByteTavern and GamingCy. mmonster gives 72.4, 11.5. |
| 2482 Mount Hyjal | The Barrow Deeps | 70.1, 62.0 | WoW Campfire. [Warcraft Tavern](https://www.warcrafttavern.com/forever/guides/barrow-deeps/) gives 70, 62 and ByteTavern 68.9, 62.5. |
| 2482 Mount Hyjal | Hyjal Summit | 89.8, 32.7 | See below |
| 2548 Riverglades | Krol'dok Stronghold | 37.5, 37.3 | Cave west of the main gate in ByteTavern. mmonster gives 37.5, 37.5. The gate at 39, 39 is closed. |

**Hyjal Summit** has two groups of reports. [GamingCy](https://gamingcy.com/blog/wow-forever-hyjal-summit-guide) gives the portal as 89.8, 32.7 and [Warcraft Tavern](https://www.warcrafttavern.com/forever/guides/hyjal-summit/) gives 89, 32. WoW Campfire and [PC Games](https://www.pcgames.de/World-of-Warcraft-Spiel-42971/Tipps/WoW-Forever-Raids-Entrances-Barrow-Deeps-Hyjal-Summit-Onyxias-Lair-1562289/) give about 85, 33. The PC Games screenshot shows Blizzard's explored map. Aligned with the terrain on the client's base map tiles, the road ends at a drawn gate at 89.8, 32.7. The other point is on the road leading there. Use the gate.

## Left out

- **Molten Core, Blackwing Lair, Zul'Gurub, both Ahn'Qiraj raids and Naxxramas.** On the review date only The Barrow Deeps, Hyjal Summit and Onyxia's Lair [were open](https://wowforeverprogress.com/en/raids/release-dates). Blizzard's records already place Zul'Gurub at 54.0, 17.6 in Stranglethorn Vale and Ahn'Qiraj at 29.0, 92.8 in Silithus. Recheck them when a raid opens.
- **The third Barrow Deeps door.** It is behind the last boss inside Blackmaw Hold.
- **Other instance rows in Map,** including Karazhan Crypts, Demon Fall Canyon and Manor Mistmantle. They have no entrance position and no report of being open.
- **Continent maps.** Entrances appear on zone and city maps only.

## Rechecking

Export Map, AreaPOI, AreaTrigger and UiMapAssignment from [Wago](https://wago.tools/db2/Map?build=1.60.1.71542) for the new build and repeat the projection. Compare every position in the first table. Visit the reported positions in game before treating them as exact. Run the [entrance tests](../../tests/maps/dungeons.lua) after any edit. They check each ID, range and hover label.
