# EkoSystem by EKO

A general-purpose UI for WoW Forever and Retail. Forever is the first daily-use test. A clean install keeps the player’s Blizzard layout and bindings. The player chooses each feature. If another addon is loaded, recommend where to avoid overlap and let the player decide. Disabling an Eko feature releases its UI and listeners.

## Module boundaries

Ship one EkoSystem ZIP. EkoSystem.toc loads the EkoUI core, which exposes the shared EkoSystem namespace. Each playable feature gets its own sibling folder and TOC with EkoSystem as its group and sole dependency. WoW’s AddOns panel controls loading. Every module must follow the [design language](DESIGN_LANGUAGE.md). Each module owns its options, translations, activation and teardown. No feature depends on a sibling. Users pick features in /eko and can replace a subsystem without changing the installation.

| Folder | Responsibility | Independent choices |
| --- | --- | --- |
| EkoUI | Profile resolution, module lifecycle, localized controls | Account defaults, overrides, role previews and undo |
| EkoBags | Carried inventory | Style, grouping, display order, compact empty slots, bag assignments and native sorting |
| EkoMerchant | Merchant interactions | Native window appearance, review button, quick sell, equipment inclusion, stack cap and persistent Keep and Sell rules |
| EkoFrames | Unit and group displays | Player, target, focus, pet, party and raid separately |
| EkoPlates | World unit labels | Friendly, enemy, current target, cast emphasis |
| EkoBars | Action layout | Individual bars, visibility, paging and optional rank suggestions |
| EkoAuras | Visible status effects | Player buffs, debuffs and permitted reminders |
| EkoCooldowns | Available spell timing displays | Blizzard viewer styling, group information where accessible |
| EkoChat | Conversations and filtering | Appearance, channels and guild filtering |
| EkoTools | Small utilities | Individually switchable convenience features |

EkoUI, EkoBags and EkoMerchant ship together. Both features allow only account and character scope. This restriction applies at resolution, edit and binding time. General is account-wide. The following role example applies to future role-aware modules. Future modules can register without modifying the framework. Navigation, quest databases, loot references, audio, encounters and market data can each have independent switches within the same download.

## A setting on a healing Priest

Resolve each field independently, from account → role → class → specialization → character → character slot or saved loadout → exact build. A missing value inherits. Explicit false overrides true. Keep each client’s account data in its own SavedVariables file. Use the character GUID to isolate slots. Show the winning source, selected editing scope and a way to remove just that override.

Forever uses the active talent group index. Resetting slot 1 does not change its identity. A player can designate slot 1 as healer and slot 2 as damage. Retail uses specialization and the selected saved loadout ID when available. Do not equate an active working configuration with a saved loadout. Exact-build matching is opt-in by writing to the build scope, using a talent export when available. An unresolved identity must never cause a write to a broader scope. Re-evaluate on login and talent events. Defer changes in combat. Never change talents or keys. Preview role changes before applying them to selected features and allow undo.

## Client findings

On 16 December 2026 the local executables reported Forever 1.60.1.71427 and Retail 12.1.7.71423. Installed manifests corroborated interfaces 16001 and 120107. Each shipped TOC declares both interfaces, with runtime capability checks for shared code. Both clients use modern UI code. The [Forever constants](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_ProjectConstants/Camelot/ProjectConstants.lua) distinguish Camelot from Mainline. Guard missing constants, and detect features independently of the patch number.

The [Forever](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_APIDocumentationGenerated) and [Retail](https://github.com/Gethe/wow-ui-source/tree/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_APIDocumentationGenerated) source snapshots had identical generated definitions for Container, MerchantFrame, Bank, ClassTalents and SpecializationInfo. GameRules differed. Runtime rules can still differ. The [Forever talent UI](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_PlayerSpells/Camelot/ClassTalents/Blizzard_ClassTalentsFrame.lua) and [Retail loadout UI](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_PlayerSpells/ClassTalents/Blizzard_ClassTalentsFrame.lua) demonstrate why the adapters differ.

The [TOC DefaultState](https://warcraft.wiki.gg/wiki/The_TOC_Format#DefaultState) for EkoBags is disabled. Loading the module through AddOns is the sole inventory opt-in. Ignore legacy `combined` preferences without deleting saved data. EkoBags uses the [native combined container](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua) for slots, search, tooltips and drag behavior. A temporary display change must leave saved Blizzard preferences intact. A bag open can request one native sort. Never schedule a delayed surprise sort after an unsafe opening.

### Window focus

The shared widgets order visible suite windows by their last opening or click. While at least two are visible, follow the first mouse focus on GLOBAL_MOUSE_DOWN as both reviewed clients do in `Blizzard_Menu/Menu.lua`. Stop at a forbidden or secret region. EkoBags claims only the combined host and currently paired containers. This includes their children without adding scripts to native buttons.

Both clients place the combined and individual containers at MEDIUM in `Blizzard_UIPanels_Game/Mainline/ContainerFrame.xml`. Keep that order intact. EkoUI places its own dialogs at DIALOG above the bags or LOW below them, spacing their levels by 16 to keep the dropdown and its controls with the owning dialog. Protected changes wait for combat to end. Closing or disabling a window removes it from the order.

### Native inventory adapter

With Sort on opening enabled, request a sort on the first safe opening after login or reload. Compare carried slots with the last sort in memory, including bag capacity, empty positions, item identity and quantity. The manual button always requests a safe sort. Both paths record the layout when `SortBags` returns. A delayed bag update can reflect Blizzard moving or combining ordinary stacks. Accept that result for up to one second while quantities, capacities and occupied key positions match. A key can move without a cursor event. Stop tracking on a key change, player drag, bag replacement or combat. The timer only expires tracking.

Both [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_FrameXMLUtil/ItemUtil.lua#L347-L362) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_FrameXMLUtil/ItemUtil.lua#L347-L362) include the keyring in carried inventory when `C_ActionBar.ShouldShowKeyring()` allows it. Scan `Enum.BagIndex.Keyring` with `C_Container.GetContainerNumSlots` and `GetContainerItemInfo` even when hidden. The native `GetKeyRingSize()` rounds the displayed slots in groups of four. Use it as a fallback when the container reports zero slots. Record occupied positions only. Ignore empty keyring expansion, bank slots and presentation changes. If a key has no valid item location or GUID, use its container item ID, count and available link. Keep ordinary bag validation strict and skip sorting on locked items or restricted data.

[Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua) generate and pool native buttons. EkoBags indexes live buttons by bag and slot, changes visible anchors and replaces the surrounding chrome. The reagent container contributes its existing buttons when available. Resolve pooled frames by bag ID. While those frames contribute slots, keep their native container stack above the combined backdrop and temporarily disable click-to-front on that backdrop. Restore the original layer settings on release. When Blizzard enables the keyring and its display preference, append its live buttons as the last labeled group only while a key is present. Keep key slots outside normal capacity, bag order and sales. Bag order is a per-profile permutation. Regular mode starts with the ordinary grid, then lists equipped quivers and ammo pouches in bag order, followed by the reagent section. Both ammunition bag types use the Quiver item class. Use the equipped item even when its slots are empty. Hidden slots reappear on item drag. Locked backpack offers are outside usable capacity. Restore native layout, mouse state and chrome when disabled. No item scripts, action attributes or binding changes are required.

Only the effective By bag layout exposes assignments, even though all layouts share the combined host. The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua#L643-L664) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua#L643-L664) menus use the same six item classes. Use Blizzard’s eligibility check and localized labels. Recheck the equipped bag GUID, bag ID and current flag before writing just the selected class with `C_Container.SetBagSlotFlag`. Read it back before updating the native filter display and refresh on `BAG_SLOT_FLAGS_UPDATED`. Leave assignments in WoW across layout changes and module disable. Assignment edits never request a sort or change cleanup and vendor exclusions.

Slot size is independent of the column count. Scale each native button with its hit area, adjust its anchor offsets to the new units and compensate the stack number to keep its font size. Resize count tiles around fixed text. Reserve space for headings, search and the footer before enlarging the grid. Restore original button and count scales when slots leave the grid, when the player returns to 100% and when the view closes.

Blizzard regenerates the combined grid when bags open, including in combat. Apply the layout as soon as native generation completes. On the queued opening pass, reuse any live special containers and request missing ones through `OpenBag`. Both [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua#L296-L323) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua#L296-L323) check whether bags may open and generate individual frames for reagents and keys outside gamepad mode.

In lockdown, check the container stack and the first free frame that accepts the bag ID in Blizzard’s enumeration order. Check its children, including released item buttons. Calling `ContainerFrame_GetOpenFrame` as a probe can hide another bag when the pool is full. Let Blizzard generate the buttons and run its own anchor pass. Suppress recursive layout during generation, then recheck the live frames and slots before styling. Leave restricted layouts and failed opens until combat ends. A blocked-action signal stops further automatic opens for the session. Defer EkoBags’ own global positioning and native restoration. Cancel pending sorts on combat entry and never queue a sort on recovery.

On close, hide paired slots immediately while Blizzard counts open bags. Restore native visuals only after closing the paired containers. Finish after a full close or on the next frame for a backpack-only toggle. Wait through combat if necessary. Reopening cancels pending cleanup.

The native bag updater runs on its own frame. Its search and item refreshes can overwrite styled regions after the bag event. Secure post-hooks repair those regions before paint. After a native layout pass, compare actual button anchors before moving anything. Filter, cooldown and item-load events normally need only empty-slot artwork. Coalesce queued events and give layout changes priority. The post-hooks are installed once and do nothing when the view is inactive.

Use Blizzard’s anchor until the first title-bar drag. Record the top left as fractions of the screen in the EkoBags account profile. Clamp the displayed position after scale, resolution and grid changes. A drag and a right-click reset each make one undoable edit. Stop tracking on hide or combat entry. Keep Blizzard’s own saved placement untouched.

EkoBags records carried money in copper by character GUID in the client’s account database on activation and PLAYER_MONEY, even with bags closed. Store the character name, realm and class token separately. Use the client’s class color at display time. Keep older combined name and realm labels readable until that character logs in again. Hovering over a native coin uses the live balance once and adds the last known balances of other characters. Leave money pickup and bank interactions to Blizzard.

### Merchant review and rules

EkoMerchant remains independent of the bag UI. The parent owns `EkoBagsDB.keep[id] = name` and `EkoBagsDB.sell[id] = name` even with EkoBags absent. These account-wide maps use positive numeric item IDs. The first run copies only explicit account and character review preferences into EkoMerchant. The `junk` key still controls the merchant launcher. Cleared overrides remain cleared across restarts. No migration enables quick sell.

The shared settings renderer accepts `{ key, label, button, help, action }` for a tool launcher. The key identifies a search destination. The core skips profile reads and writes for the action. Its callback opens the Bags tab without enabling merchant listeners or spending a sale request. The review dialog listens for bag, data and combat events only while open.

Within the EkoMerchant private table, use [B.Rules](../EkoMerchant/Rules.lua) for reads and edits. Read the current maps on demand because Reset and Undo replace the root.

| Call | Result |
| --- | --- |
| `B.Rules.get(id)` | Returns `"keep"`, `"sell"` or nil. Keep wins a saved conflict. |
| `B.Rules.list(rule)` | Returns effective `{ id, name }` entries in numeric ID order, including absent items. |
| `B.Rules.isJunk(id, quality)` | True for unprotected gray items or an explicit Sell rule. This says nothing about vendor eligibility. |
| `B.Rules.set(id, name, rule)` | Set `"keep"`, `"sell"` or nil to clear both. Writes are mutually exclusive. |
| `B.Rules.toggle(id, quality, name)` | Mark any quality for sale. Unmark a gray item with Keep and a higher quality by clearing Sell. |

Both mutators return a boolean, invalidate old selections, rebuild displayed offers and register one settings Undo. Neither submits a sale. `B.Inventory.scan(keep)` returns eligible rows, total copper and a pending flag. Passing true as its second argument lists carried stacks for management, including protected stacks. These rows cannot be offered. `B.Inventory.offer(page, keep)` checks the entire page before starting, then checks each row before its request. Compare the rule revision, rule, slot, link, ID, quantity, quality, gear classification and value. The quick-sale equipment setting filters the same rows regardless of quality.

Both reviewed [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/ContainerFrame.lua) container implementations require the merchant’s first tab for selling. Their gamepad sale check excludes repair mode. Their refund confirmation uses `C_Container.GetContainerItemPurchaseInfo(bag, slot, false)`. The generated declarations agree on the optional result and the money, item and currency fields. Leave refunds with a cost to Blizzard. Watch the native callers of `InRepairMode` and `MerchantFrame.selectedTab` because those lack generated declarations.

### Merchant visits

Quick sell defaults to Off. A saved On authorizes an automatic batch without confirmation at each merchant opening.

On [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/MerchantFrame.lua), the interaction manager shows the merchant frame separately from `MERCHANT_SHOW`. Use the first `MERCHANT_SHOW` through `MERCHANT_CLOSED` as one visit. If the frame is still hidden, capture the eligible stacks at the event and consume that selection once when the attached button appears. Skip unsafe openings. Refreshes, late prices, settings changes and Undo never start an automatic sale.

Quick sell shares a visit budget between the automatic batch and the manual button. Charge the requested stacks even if interrupted. Only closing the merchant resets the budget. Manual review requires a click on the displayed page and ignores the Quick sell limit and equipment setting. Revalidate the selection before submission and each slot immediately before use. Require a visible merchant on the selling tab and an active merchant interaction. Stop on blocked actions, changed items or loss of context. Native bulk sale cannot express a per-item keep list.

### Native merchant appearance

The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/MerchantFrame.xml) templates and merchant scripts agree. Both reuse ten shop rows for the first ten of twelve buyback slots. Item names occupy the BACKGROUND layer. Money and alternate costs anchor to the native name plates. Blizzard changes vertex colors for unavailable or unusable items and changes row spacing on tab switches.

Style merchant window defaults to Off. Its listener works independently of the inventory scanner and sale buttons. Stage mouse-transparent textures below the original regions. Retain the native stock and usability tints on partially faded slot and label art. Let each host control placement, clipping and visibility, including the last-sale shortcut, currency insets and filter. Leave gamepad prompts, tab selection, scroll and all click handlers to Blizzard.

Validate the hierarchy and original opacity before displaying the skin. Combat defers changes. Missing, restricted or incompatible regions leave the native window in use. On close, disable, reset or partial failure, hide the reusable backgrounds and restore only opacity values the skin still owns. Retain pending restoration if a region becomes restricted. A blocked styling action stops the skin for the session.

### Reset and Undo

The parent handles `/eko reset all` outside combat. Check both SavedVariables versions before replacing either database. Keep both original tables in the single session Undo action so unloaded modules, other characters and older profile fields are covered. Cancel previews and reapply General and loaded modules on reset and Undo. The default merchant settings close review and discard sale selections. EkoBags cancels pending sorts and drags and samples the current balance on refresh. The reset never changes native preferences, bag assignments or module loading.

### Version checks

EkoUI owns the account switch and highest reported suite version. Enable notifications when no preference is saved. Preserve explicit Off on upgrade. Compare the parent manifest using numeric major, minor and patch, then alpha, beta and final, with numeric prerelease counters. A report is an unverified hint. Only the installed version may be sent. Disabling clears the report and detaches the listeners. WoW has no individual prefix unregister operation.

While enabled, on login, re-enabling notifications or joining a guild or home group, send `?version` under `EkoSystemVer1` on GUILD, PARTY or RAID. A newer installation answers with its own version after a short jitter, unless it has heard an equal or newer peer. Replies never request replies. Limit each kind to once per channel per 15 seconds. Use no player identifiers, links or free text in payloads. Respect chat lockdown, trial restrictions, combat and blocked actions. Print at most one local notice per 24 hours.

The reviewed Forever and Retail snapshots above agree on ChatInfo, ChatConstants and the watched events. Both use home group membership in `Blizzard_ChatFrameBase/Shared/ChatFrameEditBox.lua`. Watch that caller because the global IsInGroup and IsInRaid lack generated declarations. Delivery and the accuracy of reports cannot be established from the send result.

## Long-term coverage

1. Stabilize the small core and inventory with both clients, languages and existing bag addons. Add bank and alt indexes as separate opt-ins. Show last-seen timestamps for caches.
2. Add everyday conveniences, independent chat and nameplate controls, then navigation, rare and book overlays. Keep existing specialists usable until each replacement is ready.
3. Build versioned content packs for quests, loot, professions and encounters. Start with one zone and one dungeon, collecting IDs, locale keys, source, permission, client, build, coordinates and prerequisites. Validate broken references, duplicate IDs and quest cycles. Review corrections as small data-only changes. Keep large audio packs outside the core and obtain rights to recordings. Review licenses before importing any third-party data.
4. Expand into unit frames, bars, aura and cooldown displays, then meters, boss warnings and market tools. Require in-game comparisons before retiring DBM or any specialist. Respect [Blizzard’s combat restrictions](https://worldofwarcraft.blizzard.com/en-us/news/24246290/combat-philosophy-and-addon-disarmament-in-midnight) and [addon policy](https://us.forums.blizzard.com/en/wow/t/ui-add-on-development-policy/24534). Treat restricted values as opaque and only display them through permitted APIs. Features that require unavailable data stay unavailable. Historical feature parity is uncertain.

## Release and maintenance plan

- Track the [UI mirror](https://github.com/Gethe/wow-ui-source) branches live, forever, ptr and forever_ptr. Compare relevant generated API signatures, events and FrameXML on changes. Confirm build/interface in game with GetBuildInfo. File a compatibility issue for a change and test before raising a manifest number. The mirror can lag behind game updates.
- The [verification workflow](VERIFY.md) defines a read-only API check and PR checks for Lua 5.1, manifests, module isolation, translations, client mocks and zip contents. Add migration tests when the schema changes. EKO handles in-game checks for protected actions, merchants and inventory separately from publishing.
- Publish one EkoSystem ZIP per release through one CurseForge listing and one GitHub release feed. Use the same build for Forever and Retail and only the Release channel on CurseForge. The archive owns the EkoSystem core folder and one sibling folder for each playable feature. Test manager updates with a child disabled. Keep settings under the parent for continuity with alpha.2. Managers update the whole suite together, preserving feature choices in SavedVariables.
- During client testing, check install, update and rollback. Verify [WowUp Hub release metadata](https://wowup.io/guide/wowup/hub) and CurseForge tags for both clients. Keep previous versions available and back up settings before migrations.
- WoW’s [sandboxed Lua](https://warcraft.wiki.gg/wiki/Lua_functions) cannot replace installed addon files. Let [WowUp](https://wowup.io/guide/options/wow-clients) check each configured client and auto-update opted-in installations while the manager runs. [CurseForge](https://support.curseforge.com/support/solutions/articles/9000202351-burning-crusade-classic-troubleshooting) also supports manager updates. Prefer updating with WoW closed and restarting. The first local build has no published feed, updater, network access or scheduled service.
