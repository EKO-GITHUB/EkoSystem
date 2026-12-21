# Library books on WoW Forever

The [book index](../../EkoMaps/Books.lua) covers the 30 standard and eight level-60 turn-ins in Taraezor's [Library Books](https://www.curseforge.com/projects/949112) 4.09 checklist. The comparison used the two active quest lists on 20 December 2026. EkoMaps uses its own markers and requires no other map addon. There are 38 local markers on 30 zone and city maps, with 13 projections on Kalimdor and 25 on Eastern Kingdoms. Retail has no corresponding collection.

## Rechecking a marker

Each row identifies a quest, its map position and the item required for that quest. Look up the quest in Warcraft DB's Forever edition and follow the objective item to its source object. Compare the object's spawn to the local marker. For example, [quest 79535](https://forever.warcraftdb.com/data/quest/79535) requires [item 213165](https://forever.warcraftdb.com/data/item/213165) from [object 421526](https://forever.warcraftdb.com/data/object/421526) in Stranglethorn Vale at 41.5, 50.9. Only a completed quest confirms the hand-in. An item in the player's bags does not establish completion.

For 34 quests, use the Forever object position rounded to five decimal places on the normalized map. For [object 386691](https://forever.warcraftdb.com/data/object/386691), project its Dun Morogh coordinates onto Ironforge before rounding. For [object 463209](https://forever.warcraftdb.com/data/object/463209) in Felwood, check 65.25, 3.24 against [Meilosh](https://forever.warcraftdb.com/data/npc/11557) at 65.65, 2.85. The book is in Timbermaw Hold. A y coordinate of 33% would put it far south of the tunnel.

## Pickup directions

The [Warcraft Tavern Forever walkthrough](https://www.warcrafttavern.com/forever/guides/library-books/) gives room, floor and object details for all 38 books. Match its English title to the quest and objective item above, then compare the walkthrough and screenshots with the local marker. The [Forever area names](https://wago.tools/db2/AreaTable?build=1.60.1.71542) help identify landmarks in other languages. The [locale entries](../../EkoMaps/Locales/enUS.lua) use the turn-in quest ID so each local and continent marker shares one hint, even before the client loads the item name.

For quest 78147, the guide gives the Raven Hill crypt entrance at 16.0, 38.5. Keep the Forever pickup at 16.6, 28.5 inside the catacombs. Entrance and trail coordinates in directions always refer to the local map. In Blackrock Mountain, compare quest 81953 on the central island with 84396 at the bottom of the chains. For 84400 use the ruined house on the east shore of Blackwood Lake at 47.3, 42.2, where the Forever guide and object agree.

## Location exceptions

The [Classic book location tables](https://www.zockify.com/wowclassic/mage/runes/) provide an independent reference for four locations where the Forever object data is missing or disagrees with the checklist. The shared geography is useful here even though the quests have changed since Season of Discovery.

| Quest | Marker | Reason |
| --- | --- | --- |
| 78124 | Darkshore 59.6, 22.2 | Ruins of Mathystra |
| 79094 | Orgrimmar 38.7, 78.4 | Valley of Spirits |
| 79093 | Loch Modan 35.6, 48.9 | Use the Thelsamar inn as in 4.09. The guide lists a second location in Westfall, and [object 408014](https://forever.warcraftdb.com/data/object/408014) only reports that second location. The Forever walkthrough describes both pickups for this one quest. EkoMaps marks Thelsamar only. |
| 78143 | The Barrens 46.0, 36.3 | Mark the cave entrance with [AreaPOI](https://wago.tools/db2/AreaPOI?build=1.60.1.71542) 1068. The scroll is in the room with the Wailing Caverns portal, outside the instance. |

Two older quests, [79953](https://forever.warcraftdb.com/data/quest/79953) and [81951](https://forever.warcraftdb.com/data/quest/81951), have no item objective in the reviewed Forever records. The addon leaves them out of its active totals. Omit those historical locations, route hints, NPCs and progress counters from the pickup layer.

## Client checks

The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestLogDocumentation.lua#L916-L929) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_APIDocumentationGenerated/QuestLogDocumentation.lua#L916-L929) declarations agree on the boolean return of `C_QuestLog.IsQuestFlaggedCompleted(questID)` and the quest ID as the first argument of `QUEST_TURNED_IN`. Blizzard uses the completion flag and listens for turn-ins in its [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_BoostTutorial/Blizzard_TutorialLogic.lua#L122) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_BoostTutorial/Blizzard_TutorialLogic.lua#L122) tutorials. A confirmed hand-in takes precedence over a remaining copy. When Hide collected books is off, include completed locations with their status.

The [Forever](https://github.com/Gethe/wow-ui-source/blob/d3c9f5a2632e742b0314bd01ac547abf30d4b8f5/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemDocumentation.lua) and [Retail](https://github.com/Gethe/wow-ui-source/blob/1b7e7107d1f403ecbffa334516e711861f8eb15e/Interface/AddOns/Blizzard_APIDocumentationGenerated/ItemDocumentation.lua) declarations agree on `C_Item.GetItemCount(itemID, true)`. The second argument includes this character’s personal bank. The remaining arguments for uses, reagent bank and account bank default to false. Compare the argument order in [Forever ItemUtil](https://github.com/Gethe/wow-ui-source/blob/d3c9f5a2632e742b0314bd01ac547abf30d4b8f5/Interface/AddOns/Blizzard_FrameXMLUtil/ItemUtil.lua#L314-L320) and [Retail ItemUtil](https://github.com/Gethe/wow-ui-source/blob/1b7e7107d1f403ecbffa334516e711861f8eb15e/Interface/AddOns/Blizzard_FrameXMLUtil/ItemUtil.lua#L314-L320). EkoMaps relies on the client’s count, including away from the bank. It never reads EkoBags snapshots. Verify the count in game after banking a book, closing the bank and logging back in.

For uncompleted quests on the displayed map, recheck counts on `BAG_UPDATE_DELAYED`, `PLAYERBANKSLOTS_CHANGED` and `BANKFRAME_OPENED`. Skip rebuilding unchanged markers. Keep locations visible if neither completion nor ownership can be established. With the filter off, report unavailable status when either fact needed for the label is missing or restricted.

Both clients' generated Item declarations allow `C_Item.GetItemInfo` to return nothing. The Loot Journal checks item IDs on `GET_ITEM_INFO_RECEIVED` before refreshing a visible entry ([Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_EncounterJournal/Mainline/Blizzard_LootJournalItems.lua#L190-L222), [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_EncounterJournal/Mainline/Blizzard_LootJournalItems.lua#L190-L222)). Request each item only on hover, retry once after a successful matching event and discard pending requests when leaving the map.

## Map projection

Use the order-zero [UiMapAssignment](https://wago.tools/db2/UiMapAssignment?build=1.60.1.71542) rows on the same world and the parent IDs from [UiMap](https://wago.tools/db2/UiMap?build=1.60.1.71542). As in the [travel generator](../../tools/map_travel.py), convert the local horizontal fraction from Region_4 toward Region_1 and the vertical fraction from Region_3 toward Region_0. Invert that transformation on the destination map. Project before rounding. Compare the set of quest and item pairs on each continent with the union of its local maps.
