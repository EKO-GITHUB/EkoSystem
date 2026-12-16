# Verifying WoW API behavior

The addon can only use interfaces exposed to third-party UI code. A function existing in the client or appearing in Blizzard’s own UI does not establish that an addon can call it in every context. Blizzard can run trusted code with different permissions. Server-side changes can alter behavior without changing a signature.

## Before relying on an action

1. Record the version and interface from **/eko status** or **/dump GetBuildInfo()**. Check **/api** in the relevant client and [its generated documentation](https://warcraft.wiki.gg/wiki/World_of_Warcraft_API). [Exported interface files](https://warcraft.wiki.gg/wiki/Viewing_Blizzard%27s_interface_code) from that build are preferable if a mirror lags.
2. Check function arguments, return types, optional fields, restrictions, corresponding events and Blizzard callers. Compare both clients. [Restrictions](https://warcraft.wiki.gg/wiki/Category%3AAPI_functions/restricted) include secure-only operations and actions requiring a real player input. [Combat data](https://worldofwarcraft.blizzard.com/en-us/news/24246290/combat-philosophy-and-addon-disarmament-in-midnight) may only be passed to allowed displays. A click and a successful protected Lua call using pcall are insufficient evidence of permission or success.
3. Exercise the exact behavior in a real client with script errors visible. Watch ADDON_ACTION_BLOCKED, ADDON_ACTION_FORBIDDEN, errors and actual changes in state. Never try to bypass a restriction. Disable the affected action when unavailable. Retest on both clients after an API change.

**Merchant example.** [UseContainerItem](https://warcraft.wiki.gg/wiki/API%3AC_Container.UseContainerItem) is context-sensitive and documented as restricted. There is also [current addon evidence](https://www.curseforge.com/wow/addons/qol/files/9965332) of its use at merchants. EkoBags attempts this only in the click handler after confirming the visible merchant, the active merchant interaction, safe cursor state, item identity, stack size, price, quality, bag exclusions and the keep list. A signal or thrown error stops requests. The client can still decline a sale silently or sell only part of a page. Verify actual inventory and money changes. No success is inferred from calling the function. On a client that blocks it, use the review list and sell individually with Blizzard’s UI.

## What runs automatically

- The Lua harness loads EkoSystem.toc in one shared addon namespace for both flavors and all shipped language codes, UK English and an unknown locale. CI exercises the extracted ZIP. It covers module isolation, saved preferences after reload, explicit false values, role assignment, exact-build changes, deferred combat updates, sort cancellation, sale exclusions, changed stacks, closed merchants, interrupted sales, missing APIs and blocked actions. It cannot prove secure execution, visual layout, localization quality or server behavior.
- The package tool checks manifest paths, localization coverage, placeholders and archive contents. The [locale reference](https://warcraft.wiki.gg/wiki/API%3AGetAvailableLocaleInfo) lists the available GetLocale codes. [Blizzard's localization tables](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_AddOnList/Localization.lua) also include enGB and ptPT.
- The API checker reads Gethe/wow-ui-source branches live and forever. It hashes selected declarations including parameter metadata, watched events, and whole files for fragile FrameXML dependencies. Whole-file changes may be harmless. A change requests review. Missing definitions and failed downloads are verification failures. The baseline uses the two commits linked in [the design](DESIGN.md). Update the list in tools/check_api.py whenever new APIs are adopted.
- The local GitHub Actions definition runs checks on pull requests and main pushes. Once hosted with Actions enabled, it checks the API on Tuesdays and Fridays at 06:26 UTC and on manual dispatch. The workflow has read-only repository access. No job is scheduled on this computer and no public repository exists for this project yet.

## When a check fails

1. Identify the changed client, function, event or UI file. Compare the current source with the last reviewed revision. A fetch failure needs a retry. A changed declaration needs an impact assessment.
2. Reproduce using the affected client, add a regression case, and update that adapter. When the contract is unknown, leave the feature unavailable and preserve settings. Never raise interface versions merely to clear the outdated warning.
3. Run offline tests and the in-game matrix. Store archives as live.zip and forever.zip outside the repository to check a fixed pair with `python3 tools/check_api.py --snapshots PATH`. Use `--write-baseline` only after reviewing those same snapshots. Record the source commits in the change.
4. Release an updated EkoSystem archive after review. If a live build regresses, turn off the affected feature, roll back to the last compatible archive and restore matching settings from backup if needed. Other modules should remain usable.

## In-game release checklist

No live client results have been recorded for this alpha. Repeat on Forever and Retail.

- [ ] Confirm WoW lists one EkoSystem addon. Check the default layout, normal keybindings and zero automatic actions. Open /eko from chat and Settings. Enable each bag feature independently, then switch both off. Check long translated labels, cursor interactions and UI scales.
- [ ] Set a role override, a character override, a slot override and an exact build. Test inheritance, false values, undo, talent changes, a second slot or saved loadout, login and reload. Test loss of the active saved loadout.
- [ ] Verify keyboard and mouse bag opening, native search, tooltips, splitting stacks, dragging, specialty bags, reagent bags, one sort per opening, manual-only mode and restoration on disable. Check keyboard and gamepad mode if available.
- [ ] Start combat, trade, bank and merchant interactions. Confirm no unwanted sort or delayed retry. Disable competing sellers. Use disposable gray items, a keep-listed copy, an excluded bag and a quest item. Compare the preview against the vendor. Test a changed slot, a stale page, closing the merchant, a partial sale, currency and buyback. Confirm other addons see no silent setting or binding changes.
- [ ] Repeat with installed Bagnon and Scrap for overlap prompts, then with DBM, Details and TradeSkillMaster. Inspect Lua errors and blocked actions. Record client version, locale, checks passed, failures and exceptions.
