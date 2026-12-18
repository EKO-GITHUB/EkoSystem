# World map research

## Player workflows

The [CurseForge Map & Minimap list sorted by popularity](https://www.curseforge.com/wow/search?categories=map-minimap&class=addons&page=1&pageSize=50&sortBy=popularity) includes general map tools, navigation and specialist overlays. The ordering changes. These references informed different parts of EkoMaps.

| Reference | Adopted idea |
| --- | --- |
| [Mapster](https://www.curseforge.com/wow/addons/mapster) | Scale and opacity on the native world map, coordinates and a gray preview of unexplored terrain |
| [Leatrix Maps](https://www.curseforge.com/wow/addons/leatrix-maps) | Independent settings, movement fade and finding places on a map |
| [TomTom](https://www.curseforge.com/wow/addons/tomtom) | Enter a destination as a coordinate pair and receive distance and direction |
| [HandyNotes](https://www.curseforge.com/wow/addons/handynotes) | Personal points tied to specific maps |
| [OpenMap](https://www.curseforge.com/wow/addons/openmap) | Reach tools from the world map, search places and preserve the quest log |

No code, graphics or databases from other addons were imported. See the [terrain data and client checks](map-art.md) for the numerical index built from public game data. Party and raid markers stay native. The guide is assembled from each client’s own responses for the displayed map. The settings hint suggests avoiding overlap. No other addon is changed.

## Reviewed interfaces

Reviewed the [Forever source](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns) and [Retail source](https://github.com/Gethe/wow-ui-source/tree/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns). The generated declarations in [Forever](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_APIDocumentationGenerated) and [Retail](https://github.com/Gethe/wow-ui-source/tree/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_APIDocumentationGenerated) agree on the map functions used. Retail includes an additional unseen-glow field on AreaPOIInfo. Only the name and normalized position are used. EkoMaps never marks an icon seen.

- Both WorldMap implementations create a scroll child beneath the title and navbar, size fullscreen separately and register a deferred movement fader. Apply scale and alpha only on a visible window, keep the previous values and read back changes. Release on close, maximize or disable, deferring native changes through lockdown. Yield to external changes. Keep the native map fade preference untouched.
- The [Forever scroll controller](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_MapCanvas/MapCanvas_ScrollContainerMixin.lua) and [Retail scroll controller](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_MapCanvas/MapCanvas_ScrollContainerMixin.lua) differ in gamepad cursor rendering. Both normalize the mouse against the scaled canvas and process left and right clicks. Require an unmodified middle press over the unobstructed canvas to prefill the editor. All markers are Eko-owned mouse-transparent frames on the native scroll child. Match MapCanvas.ApplyPinPosition by dividing canvas offsets by each marker’s own scale. Scrolling moves the parent. Zoom changes the inverse scale and offsets.
- WorldMapCoordsPanel uses GetPlayerMapPosition on the displayed map. EkoMaps never substitutes coordinates from a different map. The minimap uses GetBestMapForUnit independently. For a destination, multiply the two normalized deltas by GetMapWorldSize’s separate yard dimensions before computing the distance and compass octant. Without positions or dimensions, fall back to the available coordinates. Movement events drive the travel display. Only a visible map tracks the mouse.
- MapUtil.FindBestAreaNameAtMouse reads explored area IDs at a Vector2D and looks up their localized names. A missing result gives no evidence that a player still needs to discover anything. GetMapInfoAtPosition can provide a region name without an exploration claim. The map link, dungeon entrance and area POI providers use the same positions and names as the guide. Missing or restricted entries are skipped.
- Blizzard's WaypointLocationDataProvider consults WorldMapTrackingPinDisabled and CanSetUserWaypointOnMap for native waypoints. EkoMaps has no native waypoint or super-tracking requests. Its destination is a session-local reference for a private marker and distance display. Clearing, disabling and reloading leave native pins, CVars, input and quest tracking alone.

## Window appearance and coordinate ownership

Both clients give the map a 67-unit title and navigation area. The filter sits beside the navigation bar on Forever and over the canvas on Retail. NavigationBar.lua pools the buttons in navList. Refresh the mouse-transparent faces after the native map changes. Keep the dropdown arrows, overflow, help and quest toggle hit targets. SetupTitle reparents BorderFrame.Bg to the map. The quest list uses QuestsFrame.ScrollFrame, with a separate parchment page for details. Native art changes are reversible alpha edits.

The player and cursor labels in WorldMapCoordsPanelTemplate are separate from the gamepad crosshair. The minimap uses MinimapCluster.MinimapContainer.PlayerCoords. The installed Forever Questie writes coordinates into BorderFrame:SetTitle. Only substitute the EkoMaps title for that readout when map coordinates are selected. No writes to Questie or coordinate preferences are needed.

PlayerMovementFrameFader writes alpha every frame even when its predicate returns false. Both WorldMap implementations register it at the end of OnShow, after OnMapChanged. Detach just this map while a window opacity or movement fade override is active. Restore the native deferred registration with its mouse and mapFade predicate on release if still visible. OnHide removes the registration itself.

### Window placement

The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua#L616-L645) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_UIParentPanelManager/Shared/UIParentPanelManager.lua#L616-L645) panel managers place the left panel at TOPLEFT relative to the named UIParent. They divide offsets by the frame's scale. The delegate can also run internally. Observe the map's own SetPoint with a secure post-hook. Capture each new native placement and reapply the player’s choice in scaled units. Leave the panel registered and preserve its scripts and layout attributes. Only replace the same single corner. A foreign placement takes precedence for that opening.

Both generated APIs mark SetPoint and SetScale protected. GetPoint offsets can be secret. Check frame access, anchor restrictions, lockdown, readback and blocked events. A drag reads cursor deltas in UIParent units and uses no native move or resize state.

The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_WorldMap/QuestLogOwnerMixin.lua#L162-L175) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_WorldMap/QuestLogOwnerMixin.lua#L162-L175) drawer changes resize the frame before updating panel positions. Include GetPanelExtraWidth and clearance for the side tabs, which begin 5 units beyond the quest panel on Forever and 3 on Retail. WorldMapSidePanelToggleTemplate reserves a 32-unit square inside the lower-right corner of the canvas. Attaching the grip below the window leaves both the toggle and quest log untouched.

The harness exercises these contracts with both client mocks. Real frame layering, blocked actions, gamepad interactions and client-specific map data still need in-game observation. See the [verification checklist](../VERIFY.md#optional-in-game-checks).
