# Bank behavior on Forever and Retail

## Live windows

Both clients give the native bank panel a pool of buttons. A new page can reuse a button for a different container and slot. The [Forever panel](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.lua#L1076-L1142) can split a bank bag across pages. Its [Camelot template](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_UIPanels_Game/Camelot/BankFrame.xml#L85-L119) allows 88 slots per page and reserves space for bag purchases. The [Retail panel](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_UIPanels_Game/Mainline/BankFrameTemplates.lua#L1077-L1174) can fill a single tab down each column. The layout must use the current buttons and their container and slot identities. A change to the grid must leave native clicks, highlights and drag destinations on those same buttons.

The [guild bank loads on demand](https://github.com/Gethe/wow-ui-source/blob/28a0b3411eda620d36866662e04400b8d27cdd2f/Interface/AddOns/Blizzard_GuildBankUI/Blizzard_GuildBankUI_Bootstrap.lua). Its [update handler](https://github.com/Gethe/wow-ui-source/blob/ff5f9e75ada8a1114ee161bf83b6ae7dcf80dd32/Interface/AddOns/Blizzard_GuildBankUI/Mainline/Blizzard_GuildBankUI.lua#L51-L232) changes the active tab when permissions change. The same 98 buttons serve each tab. Blizzard hides the columns during purchases, on access errors and for logs and tab information.

| Case from other addons | What to check in EkoBags |
| --- | --- |
| [Bagnon reported failures on reopening a later tab and on inaccessible tabs](https://www.curseforge.com/wow/addons/bagnon/files/7496913/dependencies). | Open on a tab other than the first, lose access and regain it. Let the client choose the visible tab and enforce permissions. |
| [BetterBags tests late tab updates and another member moving an item](https://github.com/Cidan/BetterBags/blob/1415b4b4d39edc7dee9e8015fdbe2b92bb82ea9d/spec/integration/guild_bank_spec.lua#L292-L435). | Switch tabs before the first response and refresh locked items. Recheck the visible grid after the update. Leave querying other tabs to Blizzard. |
| [Baganator displays logs, tab notes and transaction limits at the guild bank](https://www.curseforge.com/wow/addons/baganator/files/5132488). | Check the item log, money log, tab information and the withdrawal limit. Keep the grid clear of those controls. |
