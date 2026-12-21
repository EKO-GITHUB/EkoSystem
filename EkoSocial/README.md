# EkoSocial

EkoSocial depends only on EkoSystem. [Player guide](../docs/PLAYER_GUIDE.md#ekosocial) · [Verification](../docs/VERIFY.md#optional-in-game-checks)

## Recognition and delivery

Each interaction has an independent switch, Off by default. All enabled interactions share one Response mode, Ask by default. Both the switches and the mode support Account and Character overrides. Changing the mode cancels previews and observations across all sources. Turning off one switch clears only that source. An unavailable sending API disables responses in the selected mode without switching modes.

[Settings.lua](Settings.lua) converts legacy `true` (Ask) and `"automatic"` to On, keeping explicit Off and missing switches distinct. It resolves each character’s old choices against the old account settings before conversion. Only uniformly automatic enabled responses keep Automatic. Mixed choices become Ask. Characters inherit the account mode unless their effective choices require a different mode.

[Prompt.lua](Prompt.lua) limits previews and automatic responses together to one per 15 seconds and one per person per ten minutes. Track both the GUID and full name in memory so a named resurrection shares the same cooldown. Ignored and dismissed previews count. Never queue another response behind one already shown.

**Automatic** requests one public `C_ChatInfo.PerformEmote` with the recipient’s full name. Use `THANK` for buffs, resurrections and gifts and `CONGRATULATE` for level-ups. Require a living player outside combat, unlocked chat, chat permission and a recipient outside both group categories. Record the cooldown before dispatch. Never change targets, whisper, retry or fall back to custom chat.

**Ask** shows one personalized preview. When the displayed name contains a non-ASCII character, the preview uses Blizzard’s multilingual font family at the selected body size. The name and the text sent to chat stay unchanged.

The [Forever API change](https://warcraft.wiki.gg/wiki/Patch_1.60.1/API_changes) and [chat restrictions](https://warcraft.wiki.gg/wiki/API_SendChatMessage#Patch_changes) require physical input for custom outdoor emotes. Use `C_ChatInfo.SendChatMessage(text, "EMOTE")` only from **Send emote** or its unassigned WoW binding. The panel expires after eight seconds. Require both an unlocked chat API and permission to send chat before previewing. Recheck both group categories, chat availability, expiry, combat and life on input. Consume the offer before validation so nested callbacks cannot resend it. Make one direct call from Lua during the click or key event, then close the panel. A blocked or failed request suspends sending for the session. A successful call cannot prove delivery. The sender does not target anyone or send whispers.

## Triggers and limits

- [Buffs](Buffs.lua) consumes only helpful entries in `UNIT_AURA` additions on the player, keyed by spell ID, with a readable player caster GUID and name. Ignore full scans, ordinary instance refresh updates and unknown IDs. `UNIT_SPELLCAST_SENT` identifies the recipient of a recognized return buff. Match the same cast GUID and spell on `UNIT_SPELLCAST_SUCCEEDED` before dismissing. Missing or restricted recipients, unknown ranks and other spells cannot confirm a return. A spell may have different coverage across clients. This initial list uses classic ranks, without a claim that every rank is obtainable on each build.
- [Resurrection](Resurrection.lua) requires a matching offer without sickness. Passive post-hooks observe the native decision. An accepted offer needs a living player within ten seconds. A named request alone can qualify only while solo. When grouped, a matching target or mouseover must identify a player outside both rosters. Offers expire after 60 seconds. Hooks are installed once and remain inert while disabled.
- [Gifts](Gifts.lua) uses the NPC trade token and snapshots a one-way offer when the player accepts. The [acceptance event](https://warcraft.wiki.gg/wiki/TRADE_ACCEPT_UPDATE) may omit the second acceptance. Require the localized completion message, including up to two seconds after close. Reject outgoing items or money, currency changes, service slots, modified offers and unreadable data. Ask lets the player distinguish gifts from payments or loans.
- [Level-ups](Levels.lua) require a positive previous level and a one-level increase for the same visible friendly target or nameplate in follow range. Recheck the unit before either mode sends. Changes without a tracked token or a client event are invisible. No frame or nameplate settings are changed.

| Incoming spell | English response in Ask mode |
| --- | --- |
| Blessing of Kings | Blessing of Gratitude |
| Blessing of Might | Blessing of Appreciation |
| Blessing of Wisdom | Blessing of Endless Thanks |
| Power Word: Fortitude | Power Word: Gratitude |
| Divine Spirit | Spirit of Appreciation |
| Mark of the Wild | Mark of Gratitude |
| Thorns | Thorns of Appreciation |
| Arcane Intellect | Arcane Gratitude |
| Unending Breath | Takes a deep breath and thanks the giver |
| Water Walking | Promises to remember the giver at the next river |

## Reviewed APIs

The [Forever](https://github.com/Gethe/wow-ui-source/blob/d3c9f5a2632e742b0314bd01ac547abf30d4b8f5/Interface/AddOns/Blizzard_Fonts_Shared/Shared/Fonts.xml) and [Retail](https://github.com/Gethe/wow-ui-source/blob/1b7e7107d1f403ecbffa334516e711861f8eb15e/Interface/AddOns/Blizzard_Fonts_Shared/Shared/Fonts.xml) definitions of `SystemFont_Med1` include Roman, Russian, Korean and both Chinese faces. Both clients declare `FontString:SetFontHeight` and use it in `CompactUnitFrame.lua`. Resize the inherited family directly. Calling `SetFont` with the file returned by `GetFont` selects just one face.

For Automatic, the [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrameEditBox.lua#L277) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_ChatFrameBase/Shared/ChatFrameEditBox.lua#L277) callers pass an emote token and target text to `PerformEmote`. Both clients define the two tokens in `ChatEmoteConstants.lua`. The generated `ChatInfoDocumentation.lua` marks the function restricted and names its boolean result `success`, while the native callers interpret it as `restricted`. Ignore the result. A blocked-action event or thrown error suspends sending for the session. Neither the declaration nor the native callers prove an addon can send an automatic emote in a particular context.

Compared generated declarations and Blizzard callers in [Forever d3c9f5a](https://github.com/Gethe/wow-ui-source/tree/d3c9f5a2632e742b0314bd01ac547abf30d4b8f5/Interface/AddOns) and [Retail 1b7e710](https://github.com/Gethe/wow-ui-source/tree/1b7e7107d1f403ecbffa334516e711861f8eb15e/Interface/AddOns). The [API watch](../tools/check_api.py) covers event payloads, unit, aura, group and chat calls, and native callers for legacy trade slot and money globals. The new declarations match across both. Differences in the aura button timer and target frame layout do not affect caster names or level events.

Both clients declare `C_SocialRestrictions.CanSendChat()` as a boolean check for player chat eligibility. The native `ChatFrameEditBoxBaseMixin:SendText` calls `C_ChatInfo.SendChatMessage` for custom emotes. Its language argument is optional. The generated declaration flags restrictions, including one for macro chat during instance encounters. EkoSocial does not run macros. Neither the eligibility check nor the Lua tests establish that the client accepts a particular hardware event.

Both clients use `GetAuraCasterGUID` and `UnitNameFromGUID` in Blizzard_AuraContainer. Native CastSequenceManager correlates spellcast events. UnitPopupSharedUtils checks group membership and interaction range. GameDialogDefs distinguishes accept and decline. TradeFrame reads NPC and seven slots including the service slot. MoneyFrame reads player and target money. TargetFrame and Blizzard_NamePlates establish unit and visibility events. Neither source inspection nor the Lua harness proves availability of a spell, unrestricted data or server delivery. In-game verification remains separate.
