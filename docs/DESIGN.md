# EkoSystem by EKO

A general-purpose UI for WoW Forever and Retail. Forever is the first daily-use test. A clean install keeps the player’s Blizzard layout and bindings. The player chooses each feature. If another addon is loaded, recommend where to avoid overlap and let the player decide. Disabling an Eko feature releases its UI and listeners.

## Module boundaries

Ship one small EkoUI dependency and optional sibling folders. Each module declares its own options, activation and teardown. No feature depends on a sibling. A missing folder, unknown capability or failed optional module must leave the rest usable.

| Folder | Responsibility | Independent choices |
| --- | --- | --- |
| EkoUI | Profile resolution, module lifecycle, localized controls | Account defaults, overrides, role previews and undo |
| EkoBags | Carried inventory and merchant review | Combined view with search, sort-on-open, separate gray-item review |
| EkoFrames | Unit and group displays | Player, target, focus, pet, party and raid separately |
| EkoPlates | World unit labels | Friendly, enemy, current target, cast emphasis |
| EkoBars | Action layout | Individual bars, visibility, paging and optional rank suggestions |
| EkoAuras | Visible status effects | Player buffs, debuffs and permitted reminders |
| EkoCooldowns | Available spell timing displays | Blizzard viewer styling, group information where accessible |
| EkoChat | Conversations and filtering | Appearance, channels and guild filtering |
| EkoTools | Small utilities | Individually switchable convenience features |

Only EkoUI and EkoBags are in the initial implementation. Future modules can register without modifying the framework. Give navigation, quest databases, loot references, audio, encounters and market data their own optional downloads when warranted.

## A setting on a healing Priest

Resolve each field independently, from account → role → class → specialization → character → character slot or saved loadout → exact build. A missing value inherits. Explicit false overrides true. Keep each client’s account data in its own SavedVariables file. Use the character GUID to isolate slots. Show the winning source, selected editing scope and a way to remove just that override.

Forever uses the active talent group index. Resetting slot 1 does not change its identity. A player can designate slot 1 as healer and slot 2 as damage. Retail uses specialization and the selected saved loadout ID when available. Do not equate an active working configuration with a saved loadout. Exact-build matching is opt-in by writing to the build scope, using a talent export when available. An unresolved identity must never cause a write to a broader scope. Re-evaluate on login and talent events. Defer changes in combat. Never change talents or keys. Preview role changes before applying them to selected features and allow undo.

## Client findings

On 16 December 2026 the local executables reported Forever 1.60.1.71427 and Retail 12.1.7.71423. Installed manifests corroborated interfaces 16001 and 120107. These values are release inputs. Use one multi-interface manifest per folder, with runtime capability checks for shared code. Both clients use modern UI code. The [Forever constants](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_ProjectConstants/Camelot/ProjectConstants.lua) distinguish Camelot from Mainline. Guard missing constants, and detect features independently of the patch number.

The [Forever](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_APIDocumentationGenerated) and [Retail](https://github.com/Gethe/wow-ui-source/tree/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_APIDocumentationGenerated) source snapshots had identical generated definitions for Container, MerchantFrame, Bank, ClassTalents and SpecializationInfo. GameRules differed. Runtime rules can still differ. The [Forever talent UI](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.lua) and [Retail loadout UI](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_PlayerSpells/ClassTalents/Blizzard_ClassTalentsFrame.lua) demonstrate why the adapters differ.

Use the [native combined container](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua) for slots, search, tooltips and drag behavior. A temporary display change must leave saved Blizzard preferences intact. A bag open can request one native sort. Never schedule a delayed surprise sort after an unsafe opening. For selling, show eligible gray stacks, exclusions and total. Revalidate each selection and stop when inventory or the merchant changes. Preserve a permanent keep list across layouts. Native bulk sale cannot express a per-item keep list.

## Long-term coverage

1. Stabilize the small core and inventory with both clients, languages and existing bag addons. Add bank and alt indexes as separate opt-ins. Show last-seen timestamps for caches.
2. Add everyday conveniences, independent chat and nameplate controls, then navigation, rare and book overlays. Keep existing specialists usable until each replacement is ready.
3. Build versioned content packs for quests, loot, professions and encounters. Start with one zone and one dungeon, collecting IDs, locale keys, source, permission, client, build, coordinates and prerequisites. Validate broken references, duplicate IDs and quest cycles. Review corrections as small data-only changes. Keep large audio packs outside the core and obtain rights to recordings. Review licenses before importing any third-party data.
4. Expand into unit frames, bars, aura and cooldown displays, then meters, boss warnings and market tools. Require in-game comparisons before retiring DBM or any specialist. Respect [Blizzard’s combat restrictions](https://worldofwarcraft.blizzard.com/en-us/news/24246290/combat-philosophy-and-addon-disarmament-in-midnight) and [addon policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534). Treat restricted values as opaque and only display them through permitted APIs. Features that require unavailable data stay unavailable. Historical feature parity is uncertain.

## Release and maintenance plan

- Track the [UI mirror](https://github.com/Gethe/wow-ui-source) branches live, forever, ptr and forever_ptr. Compare relevant generated API signatures, events and FrameXML on changes. Confirm build/interface in game with GetBuildInfo. File a compatibility issue for a change and test before raising a manifest number. The mirror can lag behind game updates.
- The [verification workflow](VERIFY.md) defines a read-only API check and PR checks for Lua 5.1, manifests, module isolation, translations, client mocks and zip contents. Add migration tests when the schema changes. Require a real-client smoke test for changed protected, merchant or inventory behavior. EKO reviews releases.
- Publish per-module archives and an optional suite. Keep one package owner per folder. Mixing bundle and standalone installs can make managers overwrite or remove siblings. Declare EkoUI as required on standalone module pages. Publish a stable channel for each supported client and clearly mark opt-in betas.
- Plan separate CurseForge listings and GitHub release feeds per installable package, generated from one repository. Each feed should have one unambiguous archive per flavor or one dual-compatible zip. Test bundle recognition with managers before listing it. Use [BigWigs packager](https://github.com/BigWigsMods/packager/releases) with Forever support and [WowUp Hub release metadata](https://wowup.io/guide/wowup/hub) when publishing. Tag a known-good release, keep previous archives available and back up settings before migrations.
- WoW’s [sandboxed Lua](https://warcraft.wiki.gg/wiki/Lua_functions) cannot replace installed addon files. Let [WowUp](https://wowup.io/guide/options/wow-clients) check each configured client and auto-update opted-in installations while the manager runs. [CurseForge](https://support.curseforge.com/support/solutions/articles/9000202351-burning-crusade-classic-troubleshooting) also supports manager updates. Prefer updating with WoW closed and restarting. The first local build has no published feed, updater, network access or scheduled service.
