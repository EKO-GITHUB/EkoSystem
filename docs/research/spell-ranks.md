# Spell rank upgrades

On Forever, spells have ranks as in Vanilla. Learning a new rank does not change an action button that holds the old one. EkoTools moves the buttons that held the previous highest rank, and such spells in Blizzard’s Click Casting window, to the new one.

## What other addons do

- [Auto Spell Ranks](https://www.curseforge.com/wow/addons/auto-spell-ranks) by Moose, reviewed in version 1.2.0-forever, starts on. It replaces lower ranks on bars, gamepad layouts and in click bindings after spells change. It prints one line per spell and adds chat commands to scan, list buttons and switch the report off. It retries on a timer while the cursor is busy.

EkoTools starts off and works from the settings alone. It leaves lower ranks placed on purpose, while Auto Spell Ranks replaces every lower rank. It waits for the cursor event instead of retrying, prints one line per scan and counts a button only after reading it back. Auto Spell Ranks is All Rights Reserved. No addon code, text or artwork is included. If it is loaded, the settings footer suggests using only one of the two.

## Outdated or intended

Nothing on a button tells an outdated rank from one placed on purpose. The difference lies in what was the highest rank before. EkoTools saves the spell IDs that were the highest of their name at the last complete check, for each character. When a higher rank appears, a button with a saved ID was up to date until then and moves. Every other rank was already outdated or intended and stays. A second button with the previous highest rank moves too, because it looks the same.

The first check only records, so turning the option on cannot replace an intended rank. **Upgrade all now** does the catch-up once on request.

A spellbook can leave out known spells, for example in another specialization or early in the login. Saved IDs therefore stay until a higher rank of them is known. While Rank 6 is saved but missing from the spellbook, Rank 3 may look like the highest one. A move to a rank that is already saved is skipped, so an intended Rank 3 stays when Rank 6 returns. If a client really unlearns a spell and the player trains it again up to the same rank, the last step needs **Upgrade all now**.

## Client contract

The generated declarations below are identical in the reviewed [Forever](https://github.com/Gethe/wow-ui-source/tree/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_APIDocumentationGenerated) and [Retail](https://github.com/Gethe/wow-ui-source/tree/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_APIDocumentationGenerated) sources. `GetActionInfo` and `PlaceAction` have no declaration and `GetCursorInfo` lists no results, so the API watch covers their native callers.

| Source | Use |
| --- | --- |
| `C_SpellBook.GetSpellBookSkillLineInfo`, `GetSpellBookItemInfo` | Every entry of the player’s spellbook. Take active spells of the current specialization. `spellID` is the spell in use and `actionID` its base spell. Save both. |
| `subName`, `C_Spell.GetSpellSubtext` | The localized rank, such as “Rank 3”, “2 레벨” or “等级 2”. Empty while the spell’s data loads. |
| `C_Spell.RequestLoadSpellData`, `SPELL_TEXT_UPDATE` | Request missing text once per session and scan again when it arrives |
| `GetActionInfo(slot)` | Type, ID and subtype. The [assisted combat](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_ActionBar/Mainline/AssistedCombatManager.lua) button is a spell with the subtype `assistedcombat`. |
| `C_Spell.PickupSpell`, `PlaceAction`, `ClearCursor` | The same drop as in the native [button handler](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_ActionBar/Shared/ActionButton.lua) |
| `C_ClickBindings.GetProfileInfo`, `SetProfileByInfo` | The whole click binding profile. `actionID` is the base spell for an entry of type `Spell`. |
| `SPELLS_CHANGED`, `LEARNED_SPELL_IN_SKILL_LINE` | Start a scan one second after the last of them |

The [spellbook window](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_PlayerSpells/SpellBook/Blizzard_SpellBookFrame.lua) hides lower ranks itself when `ShowAllSpellRanks` is off. The entries behind it include every rank, whatever the setting.

## Choosing a rank

Compare the printed numbers of spells with exactly the same name. The author of Auto Spell Ranks found that Forever’s own rank chains are missing or wrong for some spells. Seal of Righteousness has two Rank 1 spells linked to each other, while its real Rank 2 has no link. `IsHighestSpellRank`, `IsSpellBookItemLowRank` and `GetSpellSkillLineAbilityRank` are therefore not used.

Move only to a higher number. If two spells share the highest one, use the spell that `C_Spell.GetSpellIDForSpellIdentifier` returns for the name when it is one of them. Otherwise leave the button alone. Save every spell that shares the highest number.

An empty text can mean that a spell has no rank or that its data has not loaded. `C_Spell.IsSpellDataCached` tells them apart. If it stays false, the first `SPELL_TEXT_UPDATE` for that spell settles the question, so a spell without any text cannot cause repeated scans. While any rank under a name is missing, leave its buttons and saved IDs alone. Spells whose name is unique need no text.

## Slots and safety

The normal bars use slots 1 to 180. [Gamepad storage](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_GamepadActionBars/ActionBindingUtil.lua) starts at `GetFirstGamepadActionStorageSlotIndex()` without gaps and ends where `IsValidGamepadActionStorageSlotIndex` turns false. The walk stops at slot 1,000 in any case.

Placing actions is restricted in combat. Check for combat before each placement and continue after `PLAYER_REGEN_ENABLED`. If the player carries something, leave it there and wait for `CURSOR_CHANGED`. After the pickup, compare the spell on the cursor and the slot once more. After the drop, clear the cursor and read the slot. A slot that refuses the spell is skipped and not reported. It does not keep the old rank saved, or a refused button would be tried forever.

The open [Click Casting window](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_ClickBindingUI/Blizzard_ClickBindingUI.lua) edits its own copy of the profile and saves all of it, so skip the bindings while it is shown and keep their saved IDs for the next check. Write the profile once with only the spell IDs changed, then read it back.

A thrown call, `ADDON_ACTION_BLOCKED` or `ADDON_ACTION_FORBIDDEN` for one of these operations stops its half for the session. Buttons and click bindings fail independently. An internal error stops both. Few Retail spells print a rank, so a scan there usually finds nothing.

The automated tests use simulated spellbooks. They cannot show how Forever orders its events, whether it accepts every placement or how it prints ranks in each language.
