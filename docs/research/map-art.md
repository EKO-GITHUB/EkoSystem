# Unexplored terrain on the world map

[Mapster](https://www.curseforge.com/wow/addons/mapster) and [Leatrix Maps](https://www.curseforge.com/wow/addons/leatrix-maps) make the shape of an unexplored zone visible. EkoMaps uses a gray preview under the normal map colors. The game still owns discovery, exploration credit and every native texture. No game images, addon databases or character exploration history are included in the terrain index.

## Data

[MapArt.lua](../../EkoMaps/MapArt.lua) contains numeric offsets, dimensions, region centers, area IDs and references to textures on the player's client. The index comes from [Wago's DB2 exports](https://wago.tools/db2/WorldMapOverlay), using [WorldMapOverlay](https://github.com/wowdev/WoWDBDefs/blob/master/definitions/WorldMapOverlay.dbd) and [WorldMapOverlayTile](https://github.com/wowdev/WoWDBDefs/blob/master/definitions/WorldMapOverlayTile.dbd) as the sources of region rectangles and tile IDs.

| Client build | Distinct zone art IDs | Region images | Tile references |
| --- | ---: | ---: | ---: |
| [Forever 1.60.1.71542](https://wago.tools/db2/WorldMapOverlay/csv?build=1.60.1.71542) | 44 | 569 | 964 |
| [Retail 12.1.7.71535](https://wago.tools/db2/WorldMapOverlay/csv?build=12.1.7.71535) | 140 | 1,825 | 11,249 |

To reproduce the index, download the six CSV exports for each build from `https://wago.tools/db2/<table>/csv?build=<build>` into an untracked directory. Use the names `<build>-<table>.csv`. The table names are `UiMap`, `UiMapXMapArt`, `UiMapArt`, `UiMapArtStyleLayer`, `WorldMapOverlay` and `WorldMapOverlayTile`. For Forever also include the three [achievement exports](#audit-against-db2). Run `py tools/map_art.py PATH --check` from the repository root to compare. For a new pair of builds, review the schemas, update the build constants, regenerate without `--check`, inspect the diff and run the map tests. Packaging and normal play require no network access to this service.

## Coverage and checks

Use the current art ID because quest phases can change a zone's image. Include only world zones with a single layer of 256-unit tiles. Accept geographic regions with an area, flags 0 or 4, no player condition, an in-bounds rectangle and complete positive file IDs. Deduplicate identical rectangles. Reject ambiguous first tiles. Skip incomplete regions and unknown layouts.

The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_SharedMapDataProviders/MapExplorationDataProvider.lua) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_SharedMapDataProviders/MapExplorationDataProvider.lua) exploration providers each use one persistent map pin. Its position and scale follow the canvas. EkoMaps draws its own mouse-transparent textures below the pin's artwork, using the native row order and power-of-two edge crops. It omits discovered regions by their first file ID. Native discoveries stay in full color. The preview releases texture references on map changes and dismissal.

For a quick comparison, Elwynn Forest uses map 1429 with art 2153 on Forever and map 37 with art 41 on Retail. Both have twelve region images. Their tile counts and crops differ. On each client, compare gray terrain with newly discovered color, pan and zoom, change zones, then turn the option off.

## Discovery cells

The comparison with installed Leatrix Maps 1.60.44 showed why terrain cells are useful for discovery. A texture can extend far beyond the place the player needs to visit. The [EkoMaps grid](../../EkoMaps/MapCells.lua) comes independently from the local Forever 1.60.1.71542 and Retail 12.1.7.71586 terrain files. It contains only horizontal runs of relevant area IDs. No Leatrix source or data is included.

To reproduce the inputs, read the local installations with [CascLib 3.0](https://github.com/ladislav-zezula/CascLib/tree/4971d363e665551ac4142f541e5f2d71f1cda653) in read-only mode. Resolve the world IDs from UiMapAssignment to root WDT file IDs using the [community listfile](https://github.com/wowdev/wow-listfile/releases/latest/download/community-listfile.csv). Each pair below gives the world ID followed by its WDT file ID.

| Client | World and WDT pairs |
| --- | --- |
| Both | 0/775971, 1/782779 |
| Forever | 2991/7198644 |
| Retail | 530/828395, 571/822688, 646/816934, 648/787837, 870/805681, 1116/842315, 1220/957721, 1642/1436413, 1643/1433921, 1669/1516755, 1718/1574136, 2222/2852007, 2278/3074621, 2303/3221063, 2362/3446043, 2374/3546386, 2444/3694921, 2454/3846618, 2464/3994581, 2512/4269080, 2548/4540375, 2552/4540695, 2570/4637866, 2601/4914790, 2694/5413167, 2706/5498355, 2738/5665807, 2771/5803806, 2858/6378051 |

1. Read the WDT MAID chunk as a 64 by 64 array in row order. The first little-endian unsigned 32-bit value in each 32-byte entry is the root ADT file ID. Skip missing files and zero IDs.
2. Read each MCNK payload of that ADT. The little-endian unsigned 32-bit fields at offsets 4, 8 and 52 are the cell column, row and area ID. Keep complete 16 by 16 tiles.
3. Write one comma-separated line per tile with no header. Start with world ID, tile column and tile row. Append the 256 area IDs from northwest to southeast in row order. The inputs were `wowf-terrain.csv` (1,796 rows) and `wow-terrain.csv` (15,409 rows). Keep these CSVs outside Git.
4. Run `py tools/map_cells.py DB2_PATH TERRAIN_PATH --check` with the DB2 export directory above and the folder containing those two CSVs. Regenerate without `--check` after reviewing changed builds. The generator filters unrelated IDs, combines adjacent cells and packs the row, first column and length minus one into three 10-bit fields.

## Matching the cursor, shading and checklist

[Cells.lua](../../EkoMaps/Cells.lua) projects the two opposite corners of the displayed map with `C_Map.GetWorldPosFromMapPos`. The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_APIDocumentationGenerated/MapDocumentation.lua) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_APIDocumentationGenerated/MapDocumentation.lua) declarations agree that this call can return nothing. Require two ordinary points in the same world, including world 0. Each cell spans 33⅓ yards. The column is `floor(512 - worldY * 0.03)` and the row is `floor(512 - worldX * 0.03)`. Clip the filled rectangles to the current map and draw steady dots on their outer edges and shared borders. Reuse the same grid for cursor lookup. The comparison with UiMapAssignment bounds found cells for 568 of 569 Forever images and 1,814 of 1,825 Retail images. Phases and client updates can change coverage.

Ordinary discoveries use the same first texture ID as the preview. Resolve the primary ID and then any alternative IDs through `C_Map.GetAreaInfo` in the player's locale. When two images reference one cell, prefer its primary area and break ties with the nearer image center. For explored positions follow the game's `MapUtil.FindBestAreaNameAtMouse` on [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_FrameXMLUtil/Mainline/MapUtil.lua#L62-L73) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_FrameXMLUtil/Mainline/MapUtil.lua#L62-L73). Prefer the native localized name except over an outstanding achievement objective. The game determines exploration credit.

## Achievement objectives

The Forever 1.60.1.71542 and Retail 12.1.7.71535 enUS DB2 exports include exploration objectives with no independent map image. Shared or missing artwork needs special handling for 14 Forever and 35 Retail objectives across nine zone layouts per client. The eye also checks the remaining Forever criteria to identify optional terrain. A missing objective stays blue above the colored map and uses the localized criterion text, falling back to the area name. If progress is unavailable on revealed terrain, the tooltip names the areas to check in achievements. The gray preview continues to use only verified image tiles.

On Forever, Stranglethorn Vale has 26 images and 27 objectives. Achievement 781 uses tree 123710. Node 123723 refers to criterion 1222, whose asset is old overlay 527 for area 19. The current overlay 5252 has a rectangle but no tiles. The outdoor approach to Zul’Gurub at 51.3, 17.6 lies inside area 19 on world 0. Check that the [regression test](../../tests/maps/stranglethorn.lua) leaves this area blue until criterion 1222 is complete.

Tirisfal Glades has a separate Undercity objective (achievement 768, criterion 1045, asset 228, area 1497). Overlay 5007 reveals the Ruins of Lordaeron on the surface. The city has no surface cells. Use the entrance at 61.9, 66.0 from Forever AreaPOI 18, projected onto map 1420. In Azshara the image for Timbermaw Hold (5354) references area 1769 in Felwood. The achievement uses Blackmaw Hold in Azshara (achievement 852, criterion 1434, asset 850, area 1216). Its cells include 38.9, 29.3 on map 1447.

An image can unlock from an area outside the achievement's criteria. Examples include Stormwind City on the Elwynn Forest map and two separate objectives on the Isle of Quel’Danas. Use the criterion's own area IDs for shading. Keep a character's unrevealed image outstanding even after account credit, except for the unrelated Felwood image in Azshara. The other Forever layouts with shared discoveries are Dun Morogh, Dustwallow Marsh, Moonglade, Teldrassil and Winterspring.

On Retail, the [generator](../../tools/map_art.py) includes objectives from Burning Steppes, Azshara, Netherstorm, Isle of Quel’Danas, Deepholm, Valley of the Four Winds, Revendreth, the Forbidden Reach and K’aresh. It uses area IDs from the achievement’s overlay even if its image is absent, incomplete, shared or outside the supported bounds. For each objective, the [map tests](../../tests/maps/exploration.lua) check a fallback position against the local terrain grid, with the Undercity entrance as the underground exception.

### Optional discoveries on Forever

For Forever 1.60.1.71542, compare each discovery in all 44 supported layouts with the exploration achievement for its own zone. Of 569 map images, 547 correspond to a criterion. Two additional criteria have no image. Seven discoveries across six zones have no corresponding requirement even though their zones have an exploration achievement.

| Zone | Achievement | Optional map discovery (area ID) |
| --- | --- | --- |
| Eastern Plaguelands | 771 | New Avalon (16335) |
| Mulgore | 736 | Skywatcher Plateau (17045) |
| Riverglades | 62354 | Krol'dok Stronghold (17780) |
| Shen'dralas | 63684 | Shen'dralas (16651) |
| Silithus | 856 | Hive'Ashi (2742) |
| Tirisfal Glades | 768 | Whispering Forest (16616), Ruins of Lordaeron (153) |

Zephras Isle (map 2521, art 2031) has 15 more map discoveries and no zone exploration achievement in this build. All 22 map-only discoveries use amber until revealed. The separate blue Undercity entrance takes priority over the Ruins of Lordaeron beneath it.

**Misty Reed Strand** is a different case. In Swamp of Sorrows (map 1435), [achievement 782](https://wago.tools/db2/Achievement?build=1.60.1.71542&filter%5BID%5D=782) includes node 123749 in tree 123738. Criterion 1233 uses [overlay 551](https://wago.tools/db2/WorldMapOverlay?build=1.60.1.71542&filter%5BID%5D=551), which lists both area 300 (Strand) and 1978 (Post). Current overlay 5256 on art 2161 lists only 300. The exports alone cannot show whether a particular character still needs the Strand.

For each zone, the [live check](../../EkoMaps/Terrain.lua) matches the criteria reported by the Legacy UI to reviewed criterion or overlay IDs. When the character still lacks a map image, a credited or omitted criterion makes it amber. A pending criterion keeps it blue. [Tests](../../tests/maps/optional.lua) cover all three outcomes. Inferring an omission requires a positive count and a distinct, recognized match with readable completion for every reported row. If that check fails, keep the ordinary blue shading for mapped criteria. A check mark still depends on discovery.

Across 21 zones, 34 ordinary map images have a narrower set of area IDs than their matching Legacy overlays. The table shows each map discovery followed by the additional Legacy areas in parentheses. These are possible differences in credit, not a list of areas to skip. The comparison excludes the separately reviewed objectives with shared or missing images described above.

| Zone | Map discovery (additional Legacy areas) |
| --- | --- |
| Arathi Highlands | Hammerfall (Drywhisker Gorge) |
| Ashenvale | Mystral Lake (Silverwind Refuge, Greenpaw Village), Fallen Sky Lake (The Dor'Danil Barrow Den), Night Run (Splintertree Post) |
| Badlands | Camp Cagg (Dustbelch Grotto), The Maker's Terrace (Uldaman) |
| Darkshore | Cliffspring River (Cliffspring Falls) |
| Deadwind Pass | Deadman's Crossing (Sleeping Gorge) |
| Dun Morogh | Kharanos (Steelgrill's Depot), Helm's Bed Lake (Ironband's Compound) |
| Durotar | Drygulch Ravine (Razorwind Canyon) |
| Duskwood | Raven Hill Cemetery (Forlorn Rowe), Darkshire (Beggar's Haunt) |
| Elwynn Forest | Forest's Edge (Westbrook Garrison), Fargodeep Mine (The Stonefield Farm, The Maclure Vineyards), Tower of Azora (Jasperlode Mine) |
| Felwood | Felpaw Village (Timbermaw Hold) |
| Feralas | The Writhing Deep (Woodpaw Hills) |
| Loch Modan | North Gate Pass (Algaz Station) |
| Silithus | The Scarab Wall (The Scarab Dais), Hive'Regal (Bronzebeard Encampment), Twilight Base Camp (The Swarming Pillar, Cenarion Hold), Southwind Village (Valor's Rest) |
| Silverpine Forest | The Shining Strand (Valgan's Field), Malden's Orchard (The Ivar Patch), Fenris Isle (The Dawning Isles) |
| Stonetalon Mountains | Windshear Crag (The Talondeep Path) |
| Stranglethorn Vale | Booty Bay (Janeiro's Point) |
| Swamp of Sorrows | Misty Reed Strand (Misty Reed Post) |
| Teldrassil | Wellspring Lake (Wellspring River) |
| Thousand Needles | Camp E'thok (Whitereach Post) |
| Westfall | Moonbrook (Stendel's Pond) |
| Wetlands | Thelgen Rock (Dun Algaz), Grim Batol (Dragonmaw Gates) |

### Crossed images in Eastern Plaguelands

Forever draws Pestilent Scar with the image of The Infectis Scar and the other way round. After a visit to Pestilent Scar alone, the game colors the scar west of Corin's Crossing and leaves the one near Light's Hope Chapel blank.

| Area (ID) | Overlay | Image in the export, x and width | Terrain cells, center x | Correct first file |
| --- | ---: | --- | ---: | ---: |
| Pestilent Scar (2622) | 5069 | 331, 235 | 655 | 7997962 |
| The Infectis Scar (2623) | 5066 | 534, 207 | 461 | 7997969 |

None of the 76 and 80 terrain cells of these areas lie inside their exported image. All of them lie inside the other one. The two textures confirm it: 7997969 includes the label Corin's Crossing. The older art 1213 has both images in the right place. For every other Forever image, more than half of the area's cells lie inside it. Retail has no crossed pair. Overlay rows 5066 and 5069 are the same in builds 1.60.1.71542 and 1.60.1.71619.

[map_art.py](../../tools/map_art.py) assigns each image to the area it depicts. The client still reports a discovery with the wrong image, so both rows keep that file as `reveal`. While one area is visited and the other is missing, EkoMaps shades the missing one above the artwork, as it does for achievement objectives. The gray preview turns the colored artwork gray inside the missing area's cells and draws the visited area in normal colors. The game's own textures stay as they are. The [regression test](../../tests/maps/crossed.lua) covers each combination of the two visits and compares every image in the zone with its terrain.

The generator stops if a new export no longer has the crossed areas. Then remove `CROSSED` from the generator and regenerate the index. Until that release, EkoMaps would show these two areas the wrong way round.

### Audit against DB2

Add [Achievement](https://wago.tools/db2/Achievement), [CriteriaTree](https://wago.tools/db2/CriteriaTree) and [Criteria](https://wago.tools/db2/Criteria) CSVs for each build to the six exports above, using the same file naming scheme. Run `py tools/check_exploration.py PATH --lua PATH_TO_LUA51`. It loads the shipped Lua index, follows the achievement tree to each type 43 criterion and resolves its asset through WorldMapOverlay. The [generator](../../tools/map_art.py) pairs Forever’s older art IDs with the current layouts. The [audit](../../tools/check_exploration.py) reports map-only discoveries and additional Legacy area IDs. Match those IDs to the enUS [AreaTable](https://wago.tools/db2/AreaTable?build=1.60.1.71542) for the tables above. The reviewed builds cover 549 Forever and 1,778 Retail criteria. Twelve additional objectives belong to the unsupported conditional map of the Maw. These checks establish data coverage. Only the game can verify individual credit.

### Client behavior

Neither client generates signatures for `GetAchievementNumCriteria` or `GetAchievementCriteriaInfo`. The [Forever Legacy UI](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_LegacySystem/Blizzard_LegacyChallengeButton.lua#L162-L172) uses the name and third result for completion. The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_ObjectiveTracker/Blizzard_AchievementObjectiveTracker.lua#L126-L130) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_ObjectiveTracker/Blizzard_AchievementObjectiveTracker.lua#L126-L130) objective trackers also read the eighth result as asset ID and the tenth as criterion ID. Match by criterion ID or by type 43 and asset ID. Both generated AchievementInfo declarations include the synchronous `CRITERIA_UPDATE` event. Listen only while a supported map with these objectives is visible. No achievement progress is saved.

## Fallback for missing cells or unavailable projections

The game supplies the shapes of the highlighted areas through the terrain textures. The exported rectangles do not describe the exact outline of each discovery. To estimate the dividing lines, the generator takes the center of each nonempty hit rectangle contained in the image. When several records share an image, it averages their distinct valid centers. An image without a valid hit rectangle uses its own center.

EkoMaps constructs a Voronoi diagram for the current layout. It clips each shared edge to the overlap of the two images. Explored regions still participate in the geometry so discoveries remove the affected dots without shifting other borders. Adjacent areas use different tints within the blue and amber palettes. A single clock updates opacity at most 30 times per second while the map shows highlighted terrain. The player's map, discovered areas and dotted borders stay steady.
