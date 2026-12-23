# What players keep installed

See the [flight timer comparison and data sources](flight-paths.md) and the [breath timer contract](breath.md) for EkoTools, and the [dungeon and raid entrances](map-dungeons.md) and [services](map-services.md) for EkoMaps. The [minimap comparison](minimaps.md) covers EkoMinimaps.

Snapshot taken 16 December 2026. **[Browse the 1,000 projects](popular.csv)** for individual purposes, categories, links, favorites, downloads and release tags. [The lifetime comparison](by-downloads.csv) has the same project IDs for joins. Both tables include libraries, historical projects, content packs and forks.

## Reading the evidence

I used the [CurseForge popularity sort](https://www.curseforge.com/wow/search?class=addons&page=1&pageSize=50&sortBy=popularity) across all WoW editions for the main list. The [total downloads sort](https://www.curseforge.com/wow/search?class=addons&page=1&pageSize=50&sortBy=total+downloads) answers a separate question about historical distribution. I retrieved structured CurseForge metadata through the [public curse.tools mirror](https://api.curse.tools/v1/mods/search?gameId=1&classId=1&sortField=2&sortOrder=desc&pageSize=50&index=0) and compared the first ten names of each list with CurseForge’s own listings. Both sets of ten matched at inspection. The website and mirror can be cached at different times.

To repeat, use [Search Mods](https://docs.curseforge.com/rest-api/) with gameId 1, classId 1, sortOrder desc, sortField 2 then 6, pageSize 50 and offsets 0 through 950 in steps of 50. Keep response order. Validate 20 full pages and 1,000 unique IDs per list. Join by ID, never by title. The position is the order returned, distinct from the separate gamePopularityRank field. Counts can change between requests and some adjacent download counts are out of numerical order. Preserve the observed ordering and timestamp any refresh.

- **558** IDs occur in both lists. Only **55** occur in both top hundreds. Lifetime totals favor old projects, frequent releases and dependencies. Downloads can include many updates by one person.
- **235** popular projects had stable file tags for both 1.60.1 and 12.1.7. Another **467** matched only the Forever version, **107** only the Retail version, and **191** neither. These are exact matches in latestFilesIndexes with releaseType 1. Empty cells mean no matching index entry. Older compatible files, incomplete indexes and prereleases can change practical compatibility. No project here was certified by launching it.
- The most common primary categories were Map & Minimap (108), Boss Encounters (79), Quests & Leveling (76), Audio & Video (75) and Libraries (62). A localization pack and a complete suite each count once. Questie and QuestieDB even occupy the first two positions. These are poor estimates of unique user demand.
- Each purpose is a short editorial description based on the listing, with project pages checked for ambiguous entries. A study area is the single most useful reference area for EkoSystem. It can differ from the publisher’s primary category. Some projects describe historical or client-specific capabilities.

## Which addons inspire loyalty?

CurseForge favoriteCount is a cumulative expression of interest. In the popularity sample the leaders are DBM (54,898), AtlasLoot Enhanced (41,010), Recount (40,577), Auctioneer (35,457) and Omen (30,674). Restricting the same sample to projects tagged for both target versions changes the leaders to DBM, Atlas (29,868), Bagnon (23,891), Bartender4 (23,148) and Auctionator (19,077). Atlas, AtlasLoot Enhanced and AtlasLoot Continued have separate IDs and purposes. The last of these matches EKO’s installed Forever fork.

The following reasons combine feature descriptions with examples of player feedback. They are qualitative interpretations. The linked discussions are small, self-selected samples, include criticism and cannot establish population-wide satisfaction.

| Reference and popularity position | What players value or struggle with | Consequence for EkoSystem |
| --- | --- | --- |
| [Questie](https://www.curseforge.com/wow/addons/questie) #1, [DungeonJournal](https://www.curseforge.com/wow/addons/dungeonjournal) #3, [RareScanner](https://www.curseforge.com/wow/addons/rarescanner) #5 | [Returning players](https://www.reddit.com/r/wowforever/comments/1xo1gf2/must_have_addons/) want to see where to go. [Dungeon prequests](https://www.reddit.com/r/wowaddons/comments/1y57xqf/can_someone_please_tell_me_if_there_exists_an/) matter before finding a group. Missing data can make a confident arrow misleading. | Show prerequisites, source and uncertainty. Use one waypoint destination. Give each overlay its own switch. |
| [Bagnon](https://www.curseforge.com/wow/addons/bagnon) #12, [Baganator](https://www.curseforge.com/wow/addons/baganator) #16, [Scrap](https://www.curseforge.com/wow/addons/scrap) #37 | [A single predictable window](https://www.reddit.com/r/classicwow/comments/1rfo8m9/anyone_elses_bagnon_not_working_with_the_latest/) becomes muscle memory. [Cross-character search and specialist bags](https://www.reddit.com/r/WowUI/comments/1b6zvth/) solve distinct problems. | Keep normal slot interactions. Allow the merchant helper without owning the bag window. Show item counts, exclusions and value before selling. |
| [DBM](https://www.curseforge.com/wow/addons/deadly-boss-mods) #7 and [BigWigs](https://www.curseforge.com/wow/addons/bigwigs) #27 | [Players still choose encounter tools](https://www.reddit.com/r/wowaddons/comments/1rz3hgp/do_i_really_need_dbm_anymore/) for selective timers and distinct audio. [Details](https://www.curseforge.com/wow/addons/details) #6 has fans who [miss older per-hit analysis](https://www.reddit.com/r/wowforever/comments/1xslmdz/how_to_see_max_or_average_damage_with_details/). | Keep DBM working until encounter coverage is independently demonstrated. Label data unavailable under combat restrictions. |
| [Plater](https://www.curseforge.com/wow/addons/plater-nameplates) #26, Platynator #49, Bartender4 #45 | [Nameplate feedback](https://www.reddit.com/r/CompetitiveWoW/comments/1u0vqic/what_platynator_profiles_are_you_guys_using/) favors readable casts and easy edits. [Bar users](https://www.reddit.com/r/WowUI/comments/1rvau10/is_bartender_not_midnight_ready_help/) have personal paging and binding conventions. | Put legibility and current-target emphasis first. Preserve bindings and make advanced edits discoverable. |
| [Spoken](https://www.curseforge.com/wow/addons/spoken) #20 and Dialogue UI #40 | [Listening](https://www.reddit.com/r/wowforever/comments/1xe38r5/do_you_guys_read_quests/) and [faster keyboard interaction](https://www.reddit.com/r/wowaddons/comments/1tcke4u/with_midnight_being_out_for_over_two_months_now/) serve different play styles. | Give text, navigation, dialogue speed and audio independent controls. |
| [EllesmereUI](https://www.curseforge.com/wow/addons/ellesmereui) #23 and [Leatrix Plus](https://www.curseforge.com/wow/addons/leatrix-plus) #9 | [Setup friction](https://www.reddit.com/r/wowforever/comments/1ykr9z5/ui_addons_question_discussion/) can persist even in popular suites. People want small changes without losing their current arrangement. | Every option shows where it comes from. Offer a reversible preview and let the player choose ownership. |

## EKO’s other priorities

The remaining personal picks span several parts of play. Use the catalog links to track the exact variants.

- Mapster #315, TomTom #19, Library Books #239 and Forever Loot Sparkles #24 suggest separate map, route, checklist and object visibility controls. AtlasLoot Continued #31 supplies the gear reference use case.
- OlympusMute #430 filters unwanted guild activity. Layer-Swap #13 coordinates transfers. Keep chat filters separate from group invitations and require a player choice before hosting.
- TradeSkillMaster #51 spans auction pricing and crafting. Separate the value source, stale-data indicator and user-confirmed market actions.
- Auto Spell Ranks #897 shows the value of a narrowly scoped Forever feature. Respect intentional lower ranks and never change action bars through a layout preset.
- BugGrabber #64 and BugSack #58 illustrate how a collector can work independently of its viewer. Keep error reporting compatible during development.

Start with these user needs. Build original features and independently sourced data over time. Do not equate old downloads with permission to reuse a database or proof that the same feature is possible today.
