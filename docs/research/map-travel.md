# World map travel data

The [travel index](../../EkoMaps/TravelData.lua) supplements the current client's responses. The four symbols are original [EkoSystem artwork](../../art/README.md). Leatrix Maps inspired the category choices. No addon code, map images, names or third-party point database are included in the index.

## Coverage

| Source | Forever 1.60.1.71542 | Retail 12.1.7.71586 |
| --- | --- | --- |
| Flight masters | 65 permanent locations on zone or city maps, also projected onto the two continent maps | Current client taxi nodes |
| Boats | 15 docks on seven routes, also shown at 12 continental harbors | Client-visible boat POIs on zones, cities and six continents |
| Portals | Both ends of the Darnassus and Rut'theran Village connection | Client-visible portal and portal room POIs |
| Road and tunnel approaches | 88 markers | 64 markers on shared routes |

There are 250 static positions on 50 Forever maps and 64 on 35 Retail maps. Retail also has 51 classified boat and portal POI IDs. Look up their positions and localized names in the client to respect phasing and availability. An area with no validated coordinates is left empty. A marker indicates a place to visit. It cannot confirm current service, character eligibility, a learned flight path, an unlocked portal or a safe route.

## Retired flight points

Forever 1.60.1.71542 still returns retired TaxiNodes records from `C_TaxiMap.GetTaxiNodesForMap`. Three share the exact position of a working flight master:

| Retired node | Name | Faction | Working node |
| --- | --- | --- | --- |
| 3206 | zzOLDBolder'ok, Riverglades | Horde | 75 Thorium Point |
| 3207 | zzOLDRiverglades, Farholde Keep | Alliance | 14 Southshore |
| 3208 | zzOLDPowderfuse Port, Riverglades | Neutral | 80 Ratchet |

Skip any live node whose name starts with `zzOLD`. The prefix is identical in the German, French, Russian, Simplified Chinese and Korean exports, which translate the names of working stations. The working node still comes from the client or the static index. Retail 12.1.7.71586 has no such records.

## Special flight points

`GetTaxiNodesForMap` also returns working stations that a player can't normally use:

| Nodes | Forever 1.60.1.71542 | Retail 12.1.7.71586 | Show |
| --- | --- | --- | --- |
| 84 Plaguewood, 85 Northpass, 86 Eastwall and 87 Crown Guard, the PvP towers in Eastern Plaguelands | `CharacterBitNumber` 0, so they can't be learned. The only paths run from 84 to 85, 86 and 87 at no cost, with none back | `CharacterBitNumber` 154, 153, 147 and 152, so they can be learned | Retail only |
| 62 (Alliance) and 63 (Horde) Nighthaven, in Moonglade | `CharacterBitNumber` 0. The only paths are 62 to 27 Rut'theran Village and 63 to 22 Thunder Bluff, at no cost | The same, with `ConditionID` 62814 on node 62 | Druids of that faction only |

The towers' `Flags` value of 1027 on Forever covers both factions, so the client reports them as Neutral. `MapTaxiNodeInfo` has only `nodeID`, `position`, `name`, `atlasName`, `faction`, `textureKit` and `isUndiscovered`. None of these tells the special stations apart and names are localized, so match them by node ID. Hide Nighthaven when the class can't be read. The static index has none of the six.

## Crossing destinations

Store each road marker’s destination UI map ID separately from the area ID used to localize its name. For instance, the Thandol Span marker names area 45 on both clients. Its destination is UI map 1417 on Forever and 14 on Retail. A live map link supplies its own destination through `linkedUiMapID`. Check that both ends are zone maps before offering [left-click navigation](maps.md#travel-overlays).

## Boat routes

Forever path 11167 stops at Menethil Harbor, Southshore and Auberdine at nodes 7, 20 and 34. Each has a 60-second delay. Show the next two destinations in that order around the loop. The old two-stop path 295 shares the Menethil and Auberdine docks and would duplicate this service. The other six routes each have two distinct stops. On path 303 the final layover repeats the first dock and arrival event.

On Retail, the [AreaPOI providers](maps.md#travel-overlays) and generated declarations on both clients support querying a specific map ID. Read the displayed map first. For Kalimdor, Eastern Kingdoms, Northrend, Zandalar, Kul Tiras and the Dragon Isles, also check the listed port maps when Boats is enabled. Convert each visible boat’s local position to continent coordinates using its map rectangle from UiMapAssignment. Skip duplicate POI IDs, unavailable names and invalid positions. Only boats can come from these secondary reads.

On continents, group adjacent piers in the same harbor at their mean position. Each sailing gets a line on hover. If a flight master overlaps the harbor, shift the boat symbol and its hover area just clear of the wing. Zooming in removes the offset as soon as both symbols fit. A zone or city retains individual piers. Native pins, personal markers and map clicks remain independent.

## Sources and reproduction

Use the [numeric index generator](../../tools/map_travel.py) with CSV exports of Blizzard's DB2 records from [Wago](https://wago.tools/db2). Save each file outside the source tree as `<build>-<table>.csv`. These inputs and the map images are for offline review only.

- Both builds use `UiMapAssignment`, `AreaTable` and `AreaPOI`. For example, [Forever assignments](https://wago.tools/db2/UiMapAssignment/csv?build=1.60.1.71542) and [Retail POIs](https://wago.tools/db2/AreaPOI/csv?build=12.1.7.71586). Use the English export to identify travel POIs during generation. The game supplies the displayed language.
- Forever also uses [TaxiNodes](https://wago.tools/db2/TaxiNodes/csv?build=1.60.1.71542), [TaxiPathNode](https://wago.tools/db2/TaxiPathNode/csv?build=1.60.1.71542) and [AreaTrigger](https://wago.tools/db2/AreaTrigger/csv?build=1.60.1.71542). Include reviewed faction and neutral stations only. Skip quest paths, test nodes and temporary towers. Use each dock's stationary node with a positive delay. The boat position can be just offshore. Portal triggers 527 and 542 identify the two ends of the village passage.
- The crossing pairs are manual estimates of roads, bridges and tunnel entrances on the map art. Compare the [Wetlands map](https://wow.zamimg.com/images/wow/classic/maps/enus/normal/11.jpg) with the [Retail version](https://wow.zamimg.com/images/wow/maps/enus/original/11.jpg), and use the same URL pattern for other area IDs. Cross-check with [terrain area samples](map-art.md#discovery-cells), signposts from GameObjects and the two builds' map assignments. Include a shared location only where the road continues on both maps. The Talondeep Path and Timbermaw Hold entrances use Forever's AreaPOI records. Locations are approximate, especially where the map artwork omits a road or several tunnels connect the same two zones.

Use `py tools/map_travel.py PATH --check` to reproduce the checked-in file. Omit `--check` to regenerate after reviewing a new build. Inspect each changed destination and run the map tests before accepting the new numbers. Normal play and packaging need no downloads.

## Coordinate checks

The game uses north and west world axes. Normalize west against Region_4 and Region_1 for horizontal position, and north against Region_3 and Region_0 for vertical position. Use the actual bounds of each target map. Reverse the calculation for the other end of a shared crossing. Use independent approaches when the road falls outside either map. Reject out-of-range points, unknown target area IDs, duplicate records and mismatched world IDs.

On Forever map 1437, the Wetlands check includes the two Menethil boats, the Alliance flight master at 9.5, 59.7, the Thandol Span to Arathi Highlands and Dun Algaz to Loch Modan. On Retail map 56, use the same two crossings and the current client's phased transport points. Verify that panning and zooming keep the markers anchored, and that saving a pin or starting navigation on the same spot still works.
