# Services and crafting stations on WoW Forever

The [service index](../../EkoMaps/ServiceData.lua) has 1,885 markers in 18 categories on Forever’s zone and city maps. It was generated on 22 December 2026 from QuestieDB 1.1.16 and Forever 1.60.1.71542. Quest givers, objectives and turn-ins are not included.

**Locations come from the [Questie](https://github.com/Questie/Questie) team.** On 22 December 2026 EKO approved the use of QuestieDB’s location data in EkoSystem. The index uses IDs, NPC flags, factions and coordinates only. The symbols, code and text are original.

## Categories

| Category | Source | Positions | Markers |
| --- | --- | --- | --- |
| Innkeepers | NPC flag 128 | 58 | 57 |
| Mailboxes | Objects named Mailbox | 127 | 106 |
| Bankers | NPC flag 256 | 32 | 14 |
| Auctioneers | NPC flag 4096 | 31 | 21 |
| Repairs | NPC flag 16384 | 339 | 189 |
| Stable masters | NPC flag 8192 | 45 | 45 |
| Battlemasters | NPC flag 2048 | 28 | 16 |
| Spirit healers | NPC flag 32 | 84 | 84 |
| Meeting stones | Objects named Meeting Stone | 18 | 17 |
| Class trainers | Questie’s Forever trainer IDs by class | 273 | 210 |
| Profession trainers | Questie’s Forever trainer IDs by profession, including riding | 325 | 277 |
| Weapon masters | Questie’s trainer IDs | 8 | 6 |
| Reagents and poisons | Vendors of 22 representative items | 84 | 77 |
| Food and drink | Vendors of 40 representative items | 286 | 174 |
| Ammunition | Vendors of eight arrows and bullets | 125 | 100 |
| Trade goods | Vendors of 24 representative items | 320 | 210 |
| Bags and potions | Vendors of 16 representative items | 101 | 91 |
| Crafting stations | Questie’s station IDs and matching object names | 319 | 191 |

The generator combines positions of the same category, side and type that would cover each other on the 1002 × 668 map canvas. It keeps one real position from each group, never an average. In a row of bankers or neighboring mailboxes, one marker stands for all of them.

## Side and class

- Use an NPC’s friendly faction as recorded: Alliance, Horde or both. Leave out NPCs hostile to both, test entries and spawns inside instances and battlegrounds.
- An object’s [FactionTemplate](https://wago.tools/db2/FactionTemplate?build=1.60.1.71542) decides its side when it has one. Most new mailboxes and all stations have none. If at least two staff members within 80 yards belong to one side, none to the other and no more than that serve both, use that side. This applied to 57 mailboxes and 155 stations. Show the rest, and all meeting stones, to both sides.
- Show class trainers for the player’s own class only. Hunters also see pet trainers and warlocks demon trainers.
- Read the side and class from the client. If either is restricted, hide the records that depend on it.

A marker does not check reputation, level, skill, stock or whether an NPC is currently present. The game’s innkeepers also sell food, so both categories mark an inn.

## Names

Category, station and special trainer names are EkoMaps translations. Profession names come from `C_TradeSkillUI.GetTradeSkillDisplayName(skillLineID)`. Both clients declare the same function and use it in the [guild member list](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_Communities/CommunitiesMemberList.lua). The readout shows the category’s symbol, then the profession, station or special trainer name and the position. If there is no such name, show the category instead. NPC names are not shipped because only the English ones would be readable everywhere.

## Professions

**Only my professions** compares each trainer's skill line with the character's. Neither client declares `GetProfessions` or `GetProfessionInfo` in its generated documentation, so this follows Blizzard’s own callers on Forever 1.60.1.71542.

- `GetProfessions()` returns an index or nil per slot. The [professions book](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_ProfessionsBook/Camelot/Blizzard_ProfessionsBook.lua#L21) reads two primary professions, First Aid, Fishing and Cooking. The [professions window](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_Professions/Camelot/Blizzard_ProfessionsFrame.lua#L4) reads two primary and five secondary slots. A slot can be nil before a filled one.
- The seventh result of `GetProfessionInfo(index)` is the skill line. Forever’s window [compares it](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_Professions/Camelot/Blizzard_ProfessionsFrame.lua#L26-L34) with the open profession’s [parent ID, or its own ID without a parent](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_ProfessionsTemplates/Blizzard_Professions.lua#L1678-L1681). So it is the profession itself, not an expansion’s part of it. The same ID goes to [the unlearn action](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_StaticPopup_Game/Mainline/GameDialogDefs.lua#L1101-L1104). The IDs match the index: 171, 164, 333, 202, 182, 165, 186, 393 and 197 are primary, 185, 129 and 356 secondary.
- If a client returns another ID, `C_SkillInfo.GetSkillLineInfoByID` gives its `parentSkillLineID`. Use a parent from the index. Zero means a skill of its own, as in Forever’s [skill list](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Camelot/SkillsFrame.lua#L174-L186). Anything else is unknown.
- `SKILL_LINES_CHANGED` has no arguments. Blizzard’s professions book and skill list both refresh on it, including their rank bars. It therefore also arrives for a skill point, and EkoMaps compares the professions before redrawing.

Riding (762) is in the trainer index but is not a profession, so its trainers always show. A missing function, an error, a restricted value or an unknown skill line shows every trainer. The callers cannot prove when the slots fill at login or what a real character returns. [Check both in game](../VERIFY.md#optional-in-game-checks).

## Coordinate check

Forever changed the bounds of Mulgore, the Eastern Plaguelands, Redridge and Stormwind. Older Classic percentages would be wrong there. QuestieDB’s package already contains its Forever corrections, so its coordinates must not be converted again.

To confirm this, the generator projects all 67 flight masters to world coordinates with UiMapAssignment and compares them with Blizzard’s own TaxiNodes. The median distance is 3.4 yards, 90% are within 5.6 and the largest is 7.0. A flight master normally stands a few yards from the node. The generator stops if any distance exceeds 15 yards. Other categories have no Blizzard position to compare with.

## Reproduction

The [generator](../../tools/map_services.py) reads the installed files as text and runs no addon code. Questie must be installed beside QuestieDB. Export UiMap, UiMapAssignment, TaxiNodes and FactionTemplate from [Wago](https://wago.tools/db2) as `<build>-<table>.csv`.

```sh
py -I tools/map_services.py "PATH/AddOns/QuestieDB/QuestieDB_Forever.toc" PATH/TO/CSV --check
```

Omit `--check` to regenerate. QuestieDB stores each record as base64 CBOR in its TOC. Values over the line limit are split into numbered parts. A Lua table with the keys 1 to n is stored as an array. This includes spawns whose only zone is AreaID 1, Dun Morogh. After an update, compare the printed totals with this page and run the [data tests](../../tests/maps/service_data.lua).

## On the map

Only the displayed map’s strings are decoded, and only for enabled categories. **Find nearest** reads one category across all maps, on a click or command and with the same side, class and profession rules. It leaves out pet and demon trainers and riding. Stormwind has the most markers, 100 for an Alliance hunter with every category on. Drawing stops at 240. Services sit one frame level below travel markers and never move them. A service that would overlap looks for a free spot up to 36 units away, then stays where it is. Zooming repeats this placement without reading the records or names again.

Leave Retail to its own tracking menu and city guides. The index and its options do not load there.
