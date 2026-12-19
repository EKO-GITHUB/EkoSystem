# Unexplored terrain on the world map

[Mapster](https://www.curseforge.com/wow/addons/mapster) and [Leatrix Maps](https://www.curseforge.com/wow/addons/leatrix-maps) make the shape of an unexplored zone visible. EkoMaps uses a gray preview under the normal map colors. The game still owns discovery, exploration credit and every native texture. No game images, addon databases or character exploration history are included in the terrain index.

## Data

[MapArt.lua](../../EkoMaps/MapArt.lua) contains numeric offsets, dimensions, region centers and references to textures on the player's client. The index comes from [Wago's DB2 exports](https://wago.tools/db2/WorldMapOverlay), using [WorldMapOverlay](https://github.com/wowdev/WoWDBDefs/blob/master/definitions/WorldMapOverlay.dbd) and [WorldMapOverlayTile](https://github.com/wowdev/WoWDBDefs/blob/master/definitions/WorldMapOverlayTile.dbd) as the sources of region rectangles and tile IDs.

| Client build | Distinct zone art IDs | Region images | Tile references |
| --- | ---: | ---: | ---: |
| [Forever 1.60.1.71542](https://wago.tools/db2/WorldMapOverlay/csv?build=1.60.1.71542) | 44 | 569 | 964 |
| [Retail 12.1.7.71535](https://wago.tools/db2/WorldMapOverlay/csv?build=12.1.7.71535) | 140 | 1,825 | 11,249 |

To reproduce the index, download the six CSV exports for each build from `https://wago.tools/db2/<table>/csv?build=<build>` into an untracked directory. Use the names `<build>-<table>.csv`. The table names are `UiMap`, `UiMapXMapArt`, `UiMapArt`, `UiMapArtStyleLayer`, `WorldMapOverlay` and `WorldMapOverlayTile`. Run `py tools/map_art.py PATH --check` from the repository root to compare. For a new pair of builds, review the schemas, update the build constants, regenerate without `--check`, inspect the diff and run the map tests. Packaging and normal play require no network access to this service.

## Coverage and checks

Use the current art ID because quest phases can change a zone's image. Include only world zones with a single layer of 256-unit tiles. Accept geographic regions with an area, flags 0 or 4, no player condition, an in-bounds rectangle and complete positive file IDs. Deduplicate identical rectangles. Reject ambiguous first tiles. Skip incomplete regions and unknown layouts.

The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_SharedMapDataProviders/MapExplorationDataProvider.lua) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_SharedMapDataProviders/MapExplorationDataProvider.lua) exploration providers each use one persistent map pin. Its position and scale follow the canvas. EkoMaps draws its own mouse-transparent textures below the pin's artwork, using the native row order and power-of-two edge crops. It omits discovered regions by their first file ID. Native discoveries stay in full color. The preview releases texture references on map changes and dismissal.

For a quick comparison, Elwynn Forest uses map 1429 with art 2153 on Forever and map 37 with art 41 on Retail. Both have twelve region images. Their tile counts and crops differ. On each client, compare gray terrain with newly discovered color, pan and zoom, change zones, then turn the option off.

## Highlighting neighbors

The game supplies the shapes of the blue areas through the terrain textures. The exported rectangles do not describe the exact outline of each discovery. To estimate the dividing lines, the generator takes the center of each nonempty hit rectangle contained in the image. When several records share an image, it averages their distinct valid centers. An image without a valid hit rectangle uses its own center.

EkoMaps constructs a Voronoi diagram for the current layout. It clips each shared edge to the overlap of the two images. Explored regions still participate in the geometry so discoveries remove the affected dots without shifting other borders. Each adjacent pair gets different blue tints. A single clock updates opacity at most 30 times per second while the map shows highlighted terrain. The player's map, discovered areas and dotted borders stay steady.
