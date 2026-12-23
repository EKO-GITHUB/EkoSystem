# Minimap research

Reviewed 23 December 2026 for a proposed EkoMinimaps module. Nothing here is implemented. Popularity positions come from the [16 December snapshot](popular.csv). Downloads, versions and dates come from the public [curse.tools mirror](https://api.curse.tools/v1/mods/446096) on the review date. No code, art, translations or data were copied from another addon.

## What players use

| Reference | Version and date | Downloads | Players use it for |
| --- | --- | --- | --- |
| [Leatrix Plus](https://www.curseforge.com/wow/addons/leatrix-plus) #9 | Forever 1.60.47, 21 December. Retail 12.1.26, 17 December | 87.0 M, whole suite | Square shape, addon buttons on hover or in one panel, header on hover |
| [MinimapButtonButton](https://www.curseforge.com/wow/addons/minimapbuttonbutton) #32 | 1.26.2, 22 December, both clients | 20.1 M | One button that opens all addon buttons |
| [SexyMap](https://www.curseforge.com/wow/addons/sexymap) #135 | 12.1.8, 9 December, both clients | 37.8 M | Shapes, borders, each button always, never or on hover, automatic zoom-out, HUD |
| [HidingBar](https://www.curseforge.com/wow/addons/hidingbar) #268 | 12.1.11, 8 December, both clients | 7.7 M | A hiding panel for minimap and DataBroker buttons |
| [OpenMap - MiniMap](https://www.curseforge.com/wow/addons/openmap-minimap-the-openmap-companion) #340 | 2.2.0, 22 December, Forever | 278 K | A painted replacement map with distant zoom, fading and a button tray |
| [FarmHud](https://www.curseforge.com/wow/addons/farmhud) #362 | 11.0.0, 7 November, Forever | 5.0 M | The minimap as a transparent gathering overlay |
| [Forever Dual Gathering](https://www.curseforge.com/wow/addons/forever-dual-gathering) #467 | 2.7.9, 17 December, Forever | 245 K | Switching between herb and ore tracking |
| [BasicMinimap](https://www.curseforge.com/wow/addons/basic-minimap) #532 | 12.1.6, 22 October, both clients | 1.2 M | Clean square map, hidden Blizzard buttons, automatic zoom-out, click shortcuts |
| [MinimapButtonBag Reborn](https://www.curseforge.com/wow/addons/minimapbuttonbag-reborn) #652 | 2.0.15-rc, 6 December, both clients | 143 K | Another button collector |
| [Tracking Eye](https://www.curseforge.com/wow/addons/tracking-eye-revisited) #980 | 21 December, Forever | 171 K | Tracking menu, automatic herb and ore switching |
| [Forever Square Minimap](https://www.curseforge.com/wow/addons/forever-square-minimap) | 1.19.1, 14 December, Forever | 22 K | Square map with addon icons on the square edge |
| [Mappy Continued](https://www.curseforge.com/wow/addons/mappy-continued) | 6.0.1, 18 December, both clients | 41 K | Square map, button stacks, separate opacity for combat and movement |

[Chinchilla](https://www.curseforge.com/wow/addons/chinchilla) (2.0 M downloads) was last released in October 2022. [Minimap Button Frame](https://www.curseforge.com/wow/addons/minimap-button-frame) dates from 2018. Neither lists a file for the current clients. [Minimap Button: Forever](https://www.curseforge.com/wow/addons/minimap-button-forever) reached 52 K downloads as another collector.

Lifetime downloads favor older projects and suites. They cannot show how many players use one minimap option.

### Licenses

HidingBar and FarmHud use GPL-3.0. Mappy Continued uses MIT. Forever Minimap states GPL version 3. MinimapButtonButton reserves all rights and forbids derivatives. GitHub detects no license for SexyMap or BasicMinimap. Treat every reference as read-only.

## What players ask for and complain about

- **Clutter from addon buttons** has the strongest evidence. Collectors hold positions 32, 268 and 652. A [SexyMap request](https://github.com/funkydude/SexyMap/issues/455) asks for a built-in collector. A [forum thread](https://us.forums.blizzard.com/en/wow/t/minimap-right-click-to-show-addon-minimaps/2247355) wants one list without a tiny button.
- **Collectors conflict** when they take over frames owned by others. See HidingBar with [Scotty](https://github.com/sfmict/HidingBar/issues/45), [EnhanceQoL](https://github.com/sfmict/HidingBar/issues/47) and [SexyMap](https://github.com/funkydude/SexyMap/issues/458). MBB captured the [group finder and queue buttons](https://github.com/pereira-a/MBB/issues/28). Mappy failed on a [secret frame width](https://github.com/Shushuda/Mappy-Continued/issues/21) while scanning for buttons.
- **Blizzard's addon menu is wanted but incomplete.** Players report [missing addons](https://github.com/funkydude/BasicMinimap/issues/161) because each addon must opt in.
- **A square map** is a [Forever forum request](https://eu.forums.blizzard.com/en/wow/t/a-square-minimap-would-be-useful/629357) from one poster, and the main feature of several new Forever addons. On Forever the [round ring remained](https://github.com/funkydude/SexyMap/issues/472) in SexyMap, and hiding it loses the [north marker](https://github.com/funkydude/SexyMap/issues/467).
- **Hiding native controls** brings repeated requests, such as the [group finder](https://github.com/funkydude/BasicMinimap/issues/134) and [expansion button](https://github.com/funkydude/SexyMap/issues/449).
- **Moving the map** is fragile. BasicMinimap's position [resets on Forever](https://github.com/funkydude/BasicMinimap/issues/163).
- **Herb and ore tracking** frustrates some Forever players. [One small thread](https://us.forums.blizzard.com/en/wow/t/gathering-using-the-mini-map/2402356) recommends automatic switching.

These are small, self-selected samples. Reddit could not be read with the tools used, so its discussions are missing here.

## Client evidence

Compared the archived Forever and Retail sources with the [Forever](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_Minimap) and [Retail](https://github.com/Gethe/wow-ui-source/tree/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_Minimap) revisions. Ten minimap, clock, Edit Mode and declaration files were identical. They also matched the mirrors on the review date, at Forever 1.60.1 (71619) and Retail 12.1.7 (71586). Nothing was tested in a running client.

Both clients load `Mainline/Minimap.lua`. Forever then applies the `Camelot` overrides.

| Area | Forever | Retail |
| --- | --- | --- |
| Shape | `UpdateMinimapConfig` sets the mask atlas `ui-hud-minimap-frame-generic-mask` on load and whenever `rotateMinimap` changes | No Lua code sets the mask. The function is empty |
| Ring | `MinimapCompassTexture`, plus `MinimapCompassTextureUnderlay` while rotating | `MinimapCompassTexture` |
| Extra parts | `MinimapCluster.DielFrame`, the day and night dial. No instance difficulty flag | Instance difficulty, crafting orders and the expansion button |
| Clock | Anchored to the right of the zone bar. A fired alarm flashes the clock text | Anchored to the top right of the zone bar |
| Addon menu | `AddonCompartmentFrame` with its own art | The same registration code |

### Shape

- `SetMaskTexture` exists on both and has no protected flag in the generated declarations. There is no getter, so the previous mask cannot be read back.
- On Forever, restore the known mask atlas. Reapply the square after `UpdateMinimapConfig`. On Retail the default is set by the engine and appears nowhere in the Lua or XML. **An exact Retail restore without a reload is unproven.** Establish the right asset in the client, or say that a reload completes the change.
- Mute the ring with alpha only. Keep Blizzard's sizes, anchors and Edit Mode values. `SetAlpha` is unprotected on both.
- `HybridMinimap` loads on demand and has its own `CircleMask` from `TempPortraitAlphaMask`. Change and restore it separately after `ADDON_LOADED`.
- Leatrix Plus gives up Rotate Minimap with a square map, and Mappy recorded [rotation glitches](https://github.com/Shushuda/Mappy-Continued/issues/2). Keep Blizzard's round map while rotation is on.
- Quest and dig site rings have setters without getters. Leave them alone, even if a round ring shows on the square map.
- The native click handler pings only inside the circle. Corners will not ping. The engine decides how far its own icons reach into the corners.

`GetMinimapShape` is a global convention, not a Blizzard API. LibDBIcon reads it for each button position and treats a missing function as `ROUND`. Publish `SQUARE` only while the square is active and restore the previous value. If another addon already defines it, leave the shape alone and name the conflict. LibDBIcon reads the shape again on `SetButtonRadius` with the current radius.

### Addon buttons

- LibDBIcon 1.0 minor 57 has public calls for listing, showing, hiding and [showing on hover](https://www.curseforge.com/wow/addons/libdbicon-1-0). `ShowOnEnter` changes alpha only. Record each button's earlier `showOnMouseover` value and restore it.
- `AddonCompartmentFrame:RegisterAddon` accepts a name, icon, click and hover callbacks on both clients. There is no matching removal method. LibDBIcon removes its own entry from `registeredAddons` and calls `UpdateDisplay`.
- `LibDBIcon:AddButtonToCompartment` writes `showInCompartment` into the other addon's saved settings. **Do not call it.** Register separate entries that forward to the button's own click and tooltip callbacks.
- Limit collection to LibDBIcon. Never scan the children of `Minimap` or reparent frames. Buttons made another way stay where they are.

### Hover, zoom and combat

- `Minimap` and `MinimapCluster` accept the mouse. Hooks on entry and exit plus one short timer cover hover without polling. Hooks cannot be removed, so they must do nothing while the option is off.
- A hidden control keeps its mouse target. Pointing at it reveals it immediately, so there is no invisible click.
- Mail, crafting orders, queues and instance difficulty stay visible. A clock alarm or an expansion button alert must reveal its control.
- Both clients already zoom with the wheel and the hover buttons. `MINIMAP_UPDATE_ZOOM` reports a change and `SetZoom(0)` returns to the widest view. The event also deserves a check when moving between indoor and outdoor zoom.
- `SetPoint`, `SetParent`, `SetScale`, `Show` and `Hide` are marked protected on frames. The proposal uses none of them on Blizzard's frames.

### Edit Mode

`MinimapCluster` is an Edit Mode system on both clients with header position, rotation, size and icon scale. Position and size already belong to Blizzard. A size change calls `SetEditModeScale` and leaves the mask alone. EkoMinimaps should write no Edit Mode value.

## Features to leave out

- **Who pinged.** `MINIMAP_PING` has secret payloads and restrictions in both declarations. Blizzard's [Midnight notes](https://warcraft.wiki.gg/wiki/Patch_12.0.0/Planned_API_changes) say `PingLocation` is no longer accessible to addons. The generated declaration carries no protected flag for it, so a missing flag alone proves nothing.
- **Right and middle-click shortcuts.** The native handler pings on every mouse button. Replacing it would lose the ping. Opening the tracking menu from an addon caused a [forbidden object error on Forever](https://github.com/funkydude/BasicMinimap/issues/160).
- **Fading in combat or while moving.** Mappy found that indoor maps and [Orgrimmar on Forever](https://github.com/Shushuda/Mappy-Continued/issues/31) need full opacity to draw. Consider it later with client tests.
- **HUD.** The terrain and its icons are one engine object. A HUD has to borrow the real minimap, which FarmHud describes as its main limit.
- **Tracking switches.** Tracking entries can be spells that need a cast. The sources do not establish what an addon may trigger. Patch 12.0.7 also [removed the icon texture setters](https://warcraft.wiki.gg/wiki/Patch_12.0.7/API_changes). Study this as a separate gathering feature.
- **Clock and coordinates.** Both clients have a clock and a coordinates option. EkoMaps owns the styled readout.
- **A replacement map.** Distant zoom needs separate map art, pins and quest layers.

## Shared work

- **EkoMaps** should read `GetMinimapShape` each time it places minimap icons, so either module can load first. Its coordinates sit four units below the map. Keep the square rim within two units.
- **The suite launcher** places the E on a circle in [Minimap.lua](../../EkoUI/Minimap.lua). It needs the square edge as well, with the same saved direction. EkoUI should own that change.
- **The settings sidebar** fits eleven modules. EkoMinimaps would be the twelfth. With one unloaded, one missing and six planned entries the list ends at 720 units in a 704-unit window. Reducing inactive rows from 36 to 32 units ends the same list at 688.
- **Conflicts** to name in the hint include SexyMap, BasicMinimap, Leatrix Plus, HidingBar, MinimapButtonButton, OpenMap - MiniMap and the square minimap addons.

## Client checks before release

1. Switch the square on and off without a reload on both clients. Compare the round edge with a fresh login.
2. Toggle Rotate Minimap and change the Edit Mode size and header position with the square on.
3. Enter a building, a dungeon and an area that uses the hybrid minimap.
4. Open the addon menu in and out of combat, left-click and right-click an entry, then turn the option off and check that every button returns.
5. Hover the hidden controls in combat. Trigger a clock alarm and new mail.
