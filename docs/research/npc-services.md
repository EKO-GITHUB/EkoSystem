# Single NPC services

The target is the extra click between greeting Gunther Weller and seeing his stock, or between greeting a Stormwind banker and opening the bank. One reply alone is ambiguous. It can also advance a story, start travel or bind a hearthstone.

## What other addons do

- [SunfyreBlazing’s Auto Gossip](https://www.curseforge.com/wow/addons/auto-gossip) offers a modifier bypass and documents combat and instance limits on Forever and Retail. Its [release history](https://www.curseforge.com/wow/addons/auto-gossip/files/9594786) describes quest checks and individual exceptions for problematic NPCs. Limiting the shortcut to service icons avoids maintaining a list of dialogue loops.
- [depthbomb’s AutoGossip](https://github.com/depthbomb/wow-autogossip) handles quest progression and multiple pages, with Shift to pause and Alt to force a choice. EkoTools uses the familiar Shift bypass. It never forces a choice past a quest or follows a conversation.
- [Ultimate Tools](https://www.curseforge.com/wow/addons/togtools/files/9783719) describes a vendor shortcut gated on one option, no quests and the merchant icon. It also [recognizes the flight master icon](https://www.curseforge.com/wow/addons/togtools/files/9969531/additional-files). EkoTools requires a known base icon. A decorative override alone could make a generic reply look like a service.

## Recognizing services

The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_APIDocumentationGenerated/GossipInfoDocumentation.lua#L365-L381) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_APIDocumentationGenerated/GossipInfoDocumentation.lua#L365-L381) option structures agree. Neither returns a service type. The [GetOptions history](https://warcraft.wiki.gg/wiki/API%3AC_GossipInfo.GetOptions) confirms the removal of the old type field and gives a vendor example. Use the numeric file ID, independent of NPC name, language or quest text.

Both CSVs named `verified-listfile.csv` and `community-listfile.csv` from [wowdev’s 202612180028 release](https://github.com/wowdev/wow-listfile/releases/tag/202612180028) give these paths under `interface/gossipframe/`. The [icon key](https://warcraft.wiki.gg/wiki/Template%3AGossip_icon) distinguishes the four services from binding, unlearning, healing and ordinary conversation.

| File ID | Texture | Window to open |
| --- | --- | --- |
| 132050 | bankergossipicon.blp | Bank |
| 132057 | taxigossipicon.blp | Flight map |
| 132058 | trainergossipicon.blp | Trainer |
| 132060 | vendorgossipicon.blp | Merchant |

These are clues to the intended service. The server still determines the result. Skip mismatched overrides, unavailable options, rewards, spells, failures, quest or movie flags and unknown fields. Allow the flag that hides the option ID. A map or trainer window leaves the destination, fare and training decision with the player.

## Native selection and handoff

The same shared handler on [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Shared/GossipFrameShared.lua#L191-L209) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_UIPanels_Game/Shared/GossipFrameShared.lua#L191-L209) already skips a single option with no quests when `selectOptionWhenOnlyOption` is set and `ForceGossip()` is false. Leave that case entirely to Blizzard. Its buttons also use `SelectOptionByIndex(orderIndex)`. Preserve zero and nonconsecutive indices. The optional `gossipOptionID` can help detect a stale page.

Watch both selection functions with secure post-hooks so an observed native, player or addon choice cancels the pending request. Never change the native handler. A close with `interactionIsContinuing` can lead into a service. Keep the visit consumed until the subsequent interaction closes. A [Classic Era double-click report](https://us.forums.blizzard.com/en/wow/t/classic-era-gossip-session-replaced-mid-selection-orphans-bank-session-%E2%80%94-bankframeclosed-never-fires/2341495) illustrates why a replaced session is unsafe to retry. The report concerns a different client and informed the tests for stale requests.

The option structure exposes no upfront cost or confirmation text. The [Forever](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_StaticPopup_Game/GameDialogDefs.lua#L2575-L2619) and [Retail](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_StaticPopup_Game/GameDialogDefs.lua#L2575-L2619) popups handle fees, codes and acceptance separately. EkoTools sends only the order index, never answers a prompt and never infers success from the call. A merchant opening still triggers the usual separately enabled auto-sale.
