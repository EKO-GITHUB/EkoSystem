# EkoSystem player guide

[Quick start](../README.md#get-started) · [Upgrading](#upgrading) · [Settings](#settings) · [EkoBags](#ekobags) · [EkoMerchants](#ekomerchants) · [EkoTools](#ekotools) · [EkoMaps](#ekomaps) · [EkoSocial](#ekosocial) · [EkoMinimaps](#ekominimaps) · [Diagnostics](#diagnostics)

## Upgrading

Close WoW and back up `Interface` and `WTF`. Move the old `EkoSystem`, `EkoBags`, `EkoMerchants`, `EkoTools`, `EkoMaps`, `EkoSocial` and `EkoMinimaps` folders out of `AddOns`. If you’re upgrading from alpha.1, move `EkoUI` too. Leave your saved settings in `WTF`.

Follow the [installation steps](../README.md#get-started). Check that all seven addon folders sit side by side directly inside `AddOns`.

**From a version before 0.44.0**, EkoMerchants replaces EkoMerchant and starts with its defaults. Your old settings and assigned keys aren’t imported. **Auto-repair equipment** is on by default and spends your character’s money, even if you had turned EkoMerchant off in **AddOns**. Your Keep and Sell lists and junk learning progress stay. Delete the old `EkoMerchant` folder from `AddOns`. If it stays, both modules run. From any version before 0.47.0, assign your review and junk keys again under **Settings → Key Bindings → EkoSystem** in WoW.

If you used the old **Junk shortcut**, assign it again under **Settings → Key Bindings → EkoSystem** in WoW. The old **Trash** shortcut and its character overrides no longer run. EkoSystem leaves the saved values in your profiles and never assigns a key for you.

Starting in 0.22.0, **Auto-repair equipment** defaults to On for new and existing profiles. To pay for repairs manually, turn it off in **/eko → EkoMerchants → Repairs** before your next visit.

If you’re upgrading from **alpha.5 or earlier**, check EkoBags in AddOns before opening your inventory. If enabled there, it now takes over your bags even if the old **Styled inventory** preference was Off. Your other EkoBags settings carry over, including **Sort on opening**, which defaults to On and moves items.

**From alpha.4** your EkoBags settings and keep list carry over. Replace the addon folders together so the shared symbol sheet is available.

**From alpha.2 or alpha.3** the same parent still owns your profiles and keep list. EkoMerchants imports existing account and character review preferences once. Quick sell starts off. Previous role, class, specialization, talent slot and build overrides are ignored for bags and merchants. Check your active settings and keep list before sorting or selling. Alpha.1 used separate settings files and requires manual restoration.

## Settings

Type `/eko`, click the silver **E** on the minimap or open **Settings → AddOns → EkoSystem**. Drag the **E** to reposition it. **General → Minimap icon** controls its visibility for the whole account in this client.

When settings, EkoBags and the EkoMerchants review window overlap, click any visible part of a window to bring it to the front. The bag settings gear also brings an already open settings window forward.

**General → Switch animations** starts off. Turn it on to see the thumb slide when you click a switch anywhere in EkoSystem. You can click again to reverse it immediately. The setting takes effect on click. All characters on this client share the preference.

Search across modules in your current language. Use one or more words from a label, choice, scope or hint. Select a result or press Enter to jump to the first match. Escape clears the search. Gray sidebar icons distinguish modules that are planned, missing or unloaded. Related settings share an illustrated heading. Hover a row or a control to read its explanation in the footer.

### When another addon does the same job

An amber notice at the bottom of a module’s settings names another loaded addon that does the same job as an EkoSystem feature you have on. It’s only a suggestion. Keep the feature in one of the two addons to avoid double sales, purchases, timers or map changes. Where one EkoSystem switch or module is enough to avoid the overlap, the notice names it.

If several map or minimap addons are loaded, the notice names the first three and counts the rest, such as **+2**. Hover a setting to read its explanation instead. EkoSystem never changes or disables the other addon, and never reads its settings.

### Account and character settings

- **Account** sets the baseline. **Character** overrides it for the current character, even when you choose Off. Unchanged settings inherit the account value.
- A blue marker and an **Account › Character** breadcrumb show overrides. The Account tab also shows the active character value. A saved override keeps its value when the account setting changes.
- On **Character**, click the curved arrow beside a setting to follow **Account** again. The arrow appears for every override, even when both values match. On **Account**, the arrow restores the default.
- **Undo** reverts your last settings change this session. It cannot reverse item movements, sales or purchases.

### Key bindings

Open WoW’s **Settings → Key Bindings → EkoSystem** to assign or clear keys. All actions start unassigned and pause while typing or in combat.

- **Toggle EkoSystem settings** opens or closes the same panel as **/eko**.
- **Send emote** sends only the visible EkoSocial preview. It appears when EkoSocial is loaded.
- **Open Keep / Sell review** opens EkoMerchants on the **Bags** tab, even away from a merchant.
- **Toggle junk on hovered bag item** marks or unmarks the item under the pointer in Blizzard’s bags or EkoBags.

The two inventory actions appear when EkoMerchants is loaded. They work with both selling options off and never sell items. WoW manages these keys, including conflicts. EkoSystem reset and Undo leave them alone.

### Reset everything

**/eko reset all** immediately restores every EkoSystem setting in this client and **clears recorded balances, saved bank snapshots, recorded flight times, saved highest spell ranks, map pins, every character’s restock list, error history, junk learning progress and both EkoMerchants lists, Keep and Sell**. It covers General, saved positions, all profiles, characters and role bindings, including settings for unloaded modules. Run it outside combat. To restore everything in one step, open **/eko** and choose **Undo** before another settings edit, a reload or logout.

The reset leaves AddOns choices, Blizzard settings, keybindings and bag assignments alone. It never sells, buys or moves items. Both selling options and restocking turn off. Update notifications and **Sort on opening** return to On. If EkoBags is active, it records your current balance again immediately and can sort items on the next safe bag opening. Other characters’ balances return as you log in with EkoBags enabled.

### Update notifications

**General → Update notifications** is on by default. EkoSystem compares versions with other players in your guild, party or raid who also have notifications enabled. If you previously switched it off, it stays off. Only your installed version is shared through WoW’s addon messages. There is no public chat post or online release check.

When a higher version is reported, a download arrow appears immediately after **EkoSystem** in the settings title. Hover over it to see the version. A local chat notice appears outside combat at most once every 24 hours, including at login if a newer version is still known. Installing that version or later clears the arrow. Switching notifications off stops sharing and forgets the report. Reports come from other players and may be incomplete or incorrect. Updates still require a separate installation.

### Fonts

Open **General → Typography → Font** to browse the fonts registered by WoW and any loaded LibSharedMedia provider. Each name uses its own font. Scroll one row at a time with the mouse wheel or drag the scrollbar. Reopening the list brings the selected font into view. Multiple styles using the same file appear once. Search by face name or file path. WoW cannot access an arbitrary desktop font. Reopen settings after another addon registers fonts.

Select a face and use **−** and **+** to adjust body size from 12 to 20. Check the sample in your language, then choose **Apply**. Some fonts lack glyphs for certain scripts even when WoW accepts the file. The **Default** button appears when the selected face or size differs from the defaults. It and **/eko font reset** restore the client’s default faces and EKO sizes. The account-wide choice affects EKO controls, leaving Blizzard’s native text alone.

## EkoBags

Enable **EkoBags** in WoW’s **AddOns** list to use it. Disable it there to return to Blizzard’s bags. The midnight-blue window restyles Blizzard’s search field and empty slots. It keeps native item buttons, tooltips, money and bag controls. Free space appears in the footer. Disable competing bag replacements while testing. Gamepad layouts retain Blizzard’s container UI.

EkoBags uses WoW’s combined bags while active and leaves your saved bag preference unchanged. If WoW can’t apply the temporary layout, Blizzard’s bags remain available. Right-click a recipe as usual to learn it.

Choose **EkoBags** in **/eko** or click the gear in your bags to open the **Bags** tab. Switch between **Bags** and **Bank** at the top without changing your **Account** or **Character** selection. Reopening EkoBags settings starts on **Bags**.

The title bar shows **EkoBags** followed by your character’s name in their class color. Hover over the title to read the full name in a narrow window.

**Drag the title bar with the left mouse button** to move the window outside combat. All characters on the account share the position in that client. **Right-click the title bar** or type **/eko bags reset** to return to Blizzard’s default position, even if the bags are closed or off-screen. You can Undo either change in settings.

**Track a currency** by selecting **Show on Backpack** in your character’s currency panel. Its icon and balance appear below the coins. Hover for details or click to open the currency panel. Narrow bags wrap the balances onto more lines. Removing the last tracked currency frees the space.

**Hover over the coins** to see your total and each character’s balance across realms. Your current character appears first. Names use each character’s class color. Log in with EkoBags enabled on each character to record their gold and class. Older balances keep their original label until then. Other characters show their last recorded balance. Forever and Retail have separate totals. Bank funds are excluded.

**Visit your character bank** with EkoBags enabled. Click **Bank** just left of the settings gear in your bags to open the saved grid. Click it again to close just that window. The warning below the grid shows when EkoBags last saved a complete visit. On Forever, your personal bank holds items only, so the saved grid shows no coins. On Retail, the coins show how much money your character carried at that visit. Account and guild banks stay separate.

**This view is read-only. Visit the bank to make changes.** Use the arrows to switch between pages on Forever or character tabs on Retail. Search by name to dim other items in place. If the current page has no matches, the search opens the first matching page. Hover over an item for its usual tooltip and hold Shift to compare it with your equipment. Escape clears a focused search, then closes the window. Closing the bags or entering combat also closes it.

The saved grid uses the same slot size, columns, order and empty slots as the live bank. Older saves show stacks together until your next complete visit records empty positions and tab boundaries. Items saved before 0.42.2 show the standard version of the item. Visit your bank once to see enchants, gems and random stats.

**Press your bag key** to open your main bags, equipped reagent bag and visible keyring together. Press it again to close them all. This works with any key assigned to **Toggle Backpack** or **Open All Bags** in WoW. EkoBags borrows those keys while it is active and leaves your saved key bindings alone. In combat, with an item on the cursor or with a key that includes Shift, Ctrl or Alt, the key opens everything except the keyring. Click the keyring button to add your keys.

Clicking the backpack opens just the main bags. Shift-click it to include the reagent bag. Closing the reagent bag or keyring leaves the main window open. Closing the main window closes them all.

Your bags also open in combat. If WoW restricts a bag or its slots, EkoBags waits until combat ends to update the layout. It skips sorting for that opening, even after combat ends.

A short message over the search field tells you when combat stops you from sorting, moving the window, resetting its position, opening the saved bank or changing bag assignments. It disappears after four seconds, when combat ends or when you close the bags.

- **Combine bags** offers one continuous grid, **Regular** or **By bag**. Regular groups ordinary bags together, then shows each specialty bag in bag order, followed by the reagent bag when equipped. Soul bags, profession bags, quivers and ammo pouches each get their own section, even when two bags have the same type. By bag gives every bag its own section. Headings show the equipped bag icon when available.
- **Bag assignments** are available only in **By bag**. Click the sliders beside an ordinary equipped bag’s name to choose one or more item types for Blizzard’s sort. Switch them all off to clear the assignment. A silver button marks an assigned bag. Hover to see its types. Changing assignments leaves items in place. Switching to **All bags** or **Regular** hides the controls and keeps WoW’s assignments. The backpack, keyring, reagent bag and specialty bags have no sliders.
- **Slots per row** applies to the whole window. Drag the slider or scroll over it to choose 6–20 slots. The leftmost position, **Automatic**, keeps the original adaptive width. On a small screen the window can shrink to keep the chosen grid visible. Changing the width never moves items.
- **Slot size** adjusts item slots, empty slots and **+ Count** tiles from 80% to 150% in 5% steps. The default is 100%. Text, controls and slots per row stay the same. If space is tight, EkoBags limits enlargement and keeps your choice for when more space is available.
- **Keyring** appears in a labeled section at the bottom when you open your bags with your bag key or click its button with your bags open. An empty keyring stays hidden there until it holds a key. With your bags closed, the button opens Blizzard’s own keyring window. Open your bags afterward to bring the keys into the grid. Key slots are excluded from free space and merchant scans.
- **Bag bar** highlights the matching visible slots when you hover over a bag, including the reagent bag and keyring. Hidden empty slots stay hidden.
- **Bag order** uses the actual bag numbers. Select a number, then its destination. Zero is the backpack. Hover for names. **Slot order** reverses positions within each bag. Both settings change the display only.
- **Sort on opening** defaults to On when EkoBags is enabled. EkoBags requests Blizzard’s sort the first time you safely open your bags after login or a UI reload and when a carried slot, stack count or bag capacity changes. It also packs keys into the first available slots of an enabled keyring, preserving their physical order even when the keyring is hidden. For example, keys in slots 2 and 4 move to slots 1 and 2. You can still reposition keys while the bags are open. Packing stops if you close the bags or start another interaction. Switch this option off to keep your key placement and show the manual **Sort** icon in the lower-left footer. The icon requests only Blizzard’s sort. Use the gear beside the X to open EkoBags settings directly.
- **Hide “Increase Backpack Size”** hides the offer and its locked placeholders. It never changes actual capacity.
- **Empty slots** can show every slot, hide them entirely or use **+ Count** to show the number of free slots, such as **+13**, at the end of each group with space. All bags share one tile in combined mode. Regular mode gives each specialty bag and the reagent bag a separate count. By bag gives each bag its own tile. Dragging an item temporarily replaces the tiles with real drop targets. The free-space counter applies when all slots are shown.

### Bank and guild bank

Open your character or account bank and **drag the title** to move it. Both banks share a position across characters, separate from your bags. Right-click the title to return to Blizzard’s position. **Undo** reverses the last move or reset.

Open **/eko → EkoBags → Bank**. The gear in either the live or saved bank takes you straight to this tab. You can also search settings for **Bank layout**. **Slots per row**, **Slot size**, **Slot order** and **Empty slots** each follow your bags until you change that setting. An Account bank setting applies to all characters unless you override it under Character. Reset a Character setting to inherit the Account bank choice. With both bank overrides cleared, the setting follows your bags again. Only the live bank allows item changes.

The window resizes around the current page and leaves room for tabs, search and money. If space is tight, EkoBags fits the grid to your screen without changing saved preferences. **+ Count** counts free slots on that page. Pick up an item to see the real drop targets.

On Forever, **Show bank bag slots** starts on. Turn it off to hide the equipped bags, empty bag sockets, price and purchase button. You still have access to their contents. Turn it back on to equip or buy another bank bag slot. On Retail, the selected tab name appears above the grid. The button next to search runs Blizzard’s bank sort only when you click it.

The guild bank still follows your bag settings. WoW controls access, withdrawal limits, logs and tab information. Locked tabs, purchase screens and restricted views keep Blizzard’s layout. Bank styling pauses in combat.

Changing the layout leaves every item in its original slot. EkoBags never transfers or sorts bank items. **Sort on opening** skips carried bags during bank and guild bank visits.

## EkoMerchants

**Auto-repair equipment** starts on under **/eko → EkoMerchants → Repairs**. At a merchant who offers repairs, EkoMerchants requests Blizzard’s **Repair All** once when you open the shop. It spends your character’s money without confirmation and never uses guild funds. To use the guild repair button yourself, turn off automatic repairs for the account or character.

After an automatic repair, a chat line that only you can see shows the exact cost. If you close the shop before the game confirms the repair, the line is skipped. Repairs you make yourself aren’t announced.

If your character cannot afford the full cost, the game blocks repairs or you open the shop in combat, use Blizzard’s repair controls when available. Selling items and changing settings during a visit do not trigger another attempt. Undo restores the setting only. It cannot refund money.

When **EkoMerchants** is enabled in **AddOns**, Blizzard’s shop and buyback tabs automatically use midnight backgrounds and a silver line below the title. This applies even if you previously turned styling off. Your selling preferences stay the same. Reset and Undo leave the styling in place.

The **Merchant** tab shows the stock in a compact list with two columns. Use the wheel or drag the scrollbar. Up to twelve items fit at once, or eight at the largest font size. Type part of a name in **Search stock** to find offers from any page in Blizzard’s current filter. Enter leaves the search field. Escape or the **×** clears it. Each item shows the price per bundle, the quantity for bundles larger than one and any stock limit. Hover over an item for its full name and tooltip or over an alternate cost for its details.

Right-click anywhere on an item to buy, left-click or drag to pick it up, and use your usual modified clicks for links, previews or buying multiple items. Blizzard handles purchase confirmations. If an offer changes, you may need to select it again. Repair, currencies and Buyback stay in place. **To sell** still uses pages so you can check each batch before selling.

**Mark known items** starts **Off**. Turn it on under **/eko → EkoMerchants → Shop** for your account or character to see recipes, mounts, pets, toys, heirlooms and other learnable items in green with a check mark if you already know or own them. One pet of a kind is enough. The check mark replaces the yellow warning triangle, the name turns white so you can read it, and **Sold out** stays visible. You can still buy a marked item.

The marks follow what the game reports and update while the shop is open. An item without a mark can still be one you know. On Forever, the game recognizes a warlock’s grimoire only for the demon you have out, so summon the matching one. Ordinary gear stays unmarked even if you collected its appearance. Only purely cosmetic items count. Buyback and Blizzard’s stock pages have no marks.

During combat, with gamepad controls or when EkoMerchants can’t verify the window or its offers or fit a full price, use Blizzard’s stock pages. To use Blizzard’s artwork or another merchant skin, disable **EkoMerchants** in **AddOns** and reload.

Open **/eko → EkoMerchants → Trash → Manage items** anywhere outside combat. This works with Blizzard’s bags, EkoBags or another inventory addon, even with both selling options off. Opening the window and changing a rule never sell items.

All four Trash tabs list items alphabetically by name, ignoring capitalization. Items without a name appear at the end by ID. This order leaves your bag slots and Quick sell unchanged.

Scroll **Bags**, **Keep list** and **Sell list** with the wheel or drag the scrollbar. Hover over an icon to see its action and the item it affects.

**Mark junk** requires a positive vendor sell price. If any carried copy has no vendor value or its price is still loading, the bin is disabled and the shortcut and drop target won’t mark it. If the item has no vendor sell price, a message in local chat tells you so. For items you no longer carry, EkoMerchants checks the price by item ID. You can still protect an item, remove an old rule or reset it.

- **Bags** shows each carried item ID once, even across several bags or stacks. The header counts item types. Prices are per item. A dash means there’s no single known positive vendor price.
- **Keep list** and **Sell list** include items you no longer carry. On all three tabs, the **check mark** protects every copy and the **bin** marks an item of any quality as junk. Click a highlighted icon again to remove the rule. Rules apply to every character on this account in this client, even when you edit from the Character tab.
- The **circular arrow** resets only that item ID’s Keep or Sell rule, completed learning visits and pending pickup or sale observation. You can reset a carried item before it has a rule. Gray items with vendor value count as junk again immediately and can auto-sell on the next visit. Higher qualities stop counting as junk. **Undo** in settings restores the previous rule and completed visits.
- **To sell** shows each eligible stack separately. The check mark protects all copies of that item. The header totals all eligible stacks. **Sell shown** offers only the displayed page of up to eight stacks for the amount on the button. Check the result with the merchant, then choose **Refresh**.

After assigning the [junk binding](#key-bindings), hover over a bag item of any quality and press your key to mark it as junk. Press again to unmark it. The rule applies to all copies across the account. Unmarking a gray item adds it to **Keep**. You’ll see the change in local chat.

A tiny bin in the top right of a slot marks junk with a known vendor sell price, including gray items you haven’t protected. It works away from merchants and with no key assigned. Sale checks still apply. Blizzard’s own coin in the top left follows the game’s rules independently.

Both selling options start off. **Show review button at merchants** adds **Review junk** beside the merchant. **/ekomerchants** and **/ekobags** toggle the same window. With either selling option enabled, you can review and sell a page at the merchant.

**Auto-sell junk** runs Quick sell once when a merchant opens, without confirmation. It sells eligible gray items and items on the Sell list. Unsafe openings, late prices, bag updates and settings edits never trigger a retry. The merchant button lets you offer the displayed count and total manually. **Include equipment in quick sell** defaults to Off and covers gray and marked equipment.

**Stacks per visit** ranges from 1 to 12 and starts at 8. The limit covers quick-sale requests across automatic and clicked batches, including interrupted requests. Closing the merchant resets it.

**Sell all eligible stacks** starts off, including after an upgrade. Turn it on under **/eko → EkoMerchants → Trash** to ignore the visit limit for Quick sell. You still need **Auto-sell junk** enabled. Hover over the yellow triangle beside the switch for the warning. **Buyback holds only the last 12 stacks. Each further sale can permanently displace an earlier one.**

Leave the shop open while the button shows progress. EkoMerchants offers one stack at a time with a short pause between requests. Closing the shop, entering combat or changing a rule stops the remaining requests. New items and late prices need a click or another visit. Turning the switch off restores your saved limit. **Sell shown** always requires a click and covers only the displayed page.

Both paths respect Keep, quest flags, bag exclusions and item checks. They skip unknown prices and items needing refund confirmation, then recheck inventory and merchant state before selling. Blizzard may reject requests. Other addons and Blizzard’s sell-all button cannot see these rules. Disable other automatic sellers before testing.

### Restock reagents, food and ammunition

**Restock at merchants** starts **Off**. Turn it on under **/eko → EkoMerchants → Restock** for your account or character. It works with selling, repairs and EkoBags off. Every character has its own list, so a mage’s runes are never bought on a warrior.

1. Visit a merchant and click **Restock list** beside the shop. With an empty list, the window opens on **Sold here**.
2. Click **Add** next to an item. It starts with one full stack, rounded down to whole bundles.
3. Under **Restock list**, type how many you want to carry and press Enter. Leaving the field saves the amount too. Escape restores the old one. **Remove** takes the item off the list.

You can also open the list with **Edit list** in settings, anywhere outside combat. It holds up to 40 items with amounts from 1 to 9999. Editing it never buys anything.

At a merchant, the silver button shows the number of items and the exact total, such as **Restock 3 items · 1g 20s**. Hover over it for each quantity and cost. **One left-click buys exactly that.** If a price, your bags or your list changes before you release the button, nothing is bought and the button shows the new total.

- The amount means “carry up to this many” in your bags. The bank doesn’t count. Only the missing part is bought, in whole bundles and never above your amount. If you want 20, carry 17 and the shop sells bundles of 5, nothing is bought and the list says why.
- If the total exceeds your money or the items don’t fit in your bags, the button is disabled and says so. It never buys a part. Quivers, reagent bags and other special bags count only for items they accept.
- If a shop sells an item twice, the lower price per item counts. Limited stock may take several clicks.
- Only stackable items sold for money alone qualify. Offers that need tokens or currencies, spells, quest items and bundles for 150 gold or more stay out. Blizzard asks for confirmation at that price.
- Items that count as junk are never bought, because Quick sell would sell them again. Choose **Keep** for a gray item you want to restock.

Large amounts are split into several requests with a short pause between them. Leave the shop open while the button shows progress. Closing the shop, entering combat, picking up an item or changing the list stops the remaining requests. Restocking and selling never run at the same time.

A request isn’t a receipt. **Check your bags and money afterward.** Everything requested counts as carried until you close the shop, so a second click never buys it twice. If something is missing, close the shop and open it again. Undo restores the list only. It cannot refund money. If WoW blocks a purchase, restocking stops for the session.

### Free one slot when your bags are full

When the backpack and all equipped general-purpose bags are full, look for the **warning triangle** beside your open bags outside combat. It works with Blizzard’s separate or combined bags and EkoBags, even with both selling options off. Excluded bags count toward fullness. Reagent bags, specialty bags, quivers, the keyring and bank do not.

Click with an empty cursor away from a merchant to review the eligible gray item or stack with the lowest total vendor value. EkoMerchants compares each slot separately. Five Partially Digested Meat at 23 copper each are worth 1 silver and 15 copper together, so they come before a Light Hunting Bow worth 3 silver and 74 copper.

EkoMerchants skips Keep entries, excluded bags, quest items, locked or lootable items, refundable purchases and items without vendor value. Marking a higher-quality item as junk never makes it eligible. If EkoMerchants can’t verify a choice, it leaves your bags alone.

Check the name, quantity and total vendor value, then choose **Cancel**, **Delete item** or **Delete stack**. **Deletion permanently removes everything in that slot. You get no money and cannot Undo or buy it back.** Each confirmation requests at most one deletion. EkoMerchants checks the bags and item again first. A changed selection needs a fresh review. Check your bags for the result and follow any prompts from WoW.

### Drag items to set junk rules

With **Auto-sell junk** on, open Blizzard’s bags or EkoBags outside combat. Hover over an icon to see its action and instructions. Drag a carried item onto the icon, or pick it up and left-click the icon. The bin and check mark sit beside the upper-left corner. The circular arrow sits beside the lower-left corner. The icons move to another edge when space is tight.

- **Bin (Set as junk)** adds all copies to the account **Sell list**, including gray items. The usual sale checks still apply.
- **Check mark (Set as NOT Junk)** adds all copies to **Keep** at any quality, even if the item was never marked. This also prevents automatic learning for that item.
- **Circular arrow (Reset)** clears this item’s rule and learning progress across the account, just like **Reset** in **Manage items**.

The item stays in its slot. Changing a rule never starts a sale. Repeating the same drop preserves **Undo**.

### Learn which items are junk

This **Trash** switch starts **Off**. It works with Blizzard’s bags and both selling options off. After you pick up an item and sell every carried copy on **five separate merchant visits**, EkoMerchants adds it to the account-wide **Sell list** and prints a local chat notice. Each visit needs a fresh pickup. Equipment and items of any quality can qualify. Keep always wins.

Learning never turns on selling. If **Auto-sell junk** is already on, Quick sell can sell learned items on future visits under the usual equipment, safety and stack limits. Choose **Keep** to protect an item. After **Reset**, learning that item again takes five new qualifying visits.

Only confirmed sales count. Quick sell requests, partial sales, bag moves and purchases from the buyback list do not count. EkoMerchants checks the merchant’s buyback list and your bags through the end of the visit. It skips uncertain results. Disable competing sellers, since other addons’ sales can look like yours.

You can turn learning off for the account or a character. This preserves existing rules and completed visit counts. Progress stays local to the account in this client across reloads. Pickups and unfinished visits are forgotten on reload.

## EkoTools

### Auto-open NPC services

Turn on **/eko → EkoTools → Automation → Auto-open NPC services** for your account or character. It starts **Off**. Talk to Gunther Weller in Stormwind to go straight to his shop, or to a banker to see your bank. EkoTools also recognizes trainers and flight masters. It opens the service only when it’s the sole choice on the first page and there are no available or active quests.

Hold **Shift** before talking to the NPC to keep EkoTools from choosing. WoW’s own shortcuts still work. EkoTools leaves other dialogue, confirmations and follow-up pages to you. It skips combat, instances and restricted interactions. If another addon also chooses dialogue, use only one of these features.

You still choose what to buy, learn or fly to. The shortcut works with flight timing off and without EkoBags or EkoMerchants. **With EkoMerchants loaded, the shop can spend personal funds on repairs and sell junk without confirmation.** Auto-repair starts on and Auto-sell junk starts off.

### Auto-upgrade spell ranks

On Forever, learning a new rank leaves the old one on your action bars. Turn on **/eko → EkoTools → Automation → Auto-upgrade spell ranks** for your account or character. Each new rank then replaces your previous highest rank on every button that held it. The switch starts **Off**. It covers every bar, including hidden ones and gamepad layouts, and the spells in WoW’s **Click Casting** window. A chat line only you can see lists each spell with its new rank.

**Lower ranks you placed on purpose stay.** With Rank 1 and Rank 6 on your bars, learning Rank 7 changes only the Rank 6 button. If you put Rank 6 or Rank 3 back on a button afterwards, it stays there too. **A second button with your previous highest rank moves as well.** Put the old rank back once to keep it there. EkoTools never changes macros, items or flyouts.

Turning the switch on moves nothing, because outdated ranks and those you placed on purpose look the same. To catch up, choose **Upgrade all now** below the switch. It moves every spell button and click binding of your current character to the highest rank you know once, **including lower ranks you placed on purpose**. Undo can’t reverse these moves. The button works only while the switch is on for that character. Close the Click Casting window first.

EkoTools checks your buttons when you turn the switch on, when you log in, after loading screens and when your spells change. It waits until you’re out of combat and your cursor is empty. While the Click Casting window is open, its bindings stay as they are until the next check. Switching the option off or using **Undo** never moves buttons back. Switching it off also forgets which ranks were your highest on the current character, so the next time starts afresh. Few Retail spells have ranks, so there’s usually nothing to move. Auto Spell Ranks also upgrades ranks, including those you placed on purpose, so use only one of the two.

### Low breath warning

Turn on **/eko → EkoTools → Warnings → Low breath warning** for your account or character. It starts **Off**. When your breath bar drops to 25% underwater, you hear the raid warning sound once and **Low breath** flashes beside the bar, including in combat. It disappears when you surface or gain water breathing. The sound can play again on your next dive or after your breath recovers above 25%.

The warning follows WoW’s breath bar. To move both, use WoW’s **Edit Mode** and drag the timer bars. The sound uses the Master volume. RestedXP Guides and EllesmereUI can show a similar warning, so use only one.

### Flight paths

Turn on **/eko → EkoTools → Travel → Flight paths** for your account or character. The switch starts **Off**. At a flight master, hover over a reachable destination to see the estimated time alongside Blizzard’s fare. Choose the flight as usual. Once you take off, a bar near the top of the screen shows your destination, progress and estimated time remaining. It disappears when you land or request an early stop.

Your ground speed appears beside the timer in yards per second, for example **30 yd/s**. It measures horizontal movement, so a steep climb can lower the reading. If WoW withholds your position or you cross maps, the timer continues while the speed is unavailable. EkoTools never saves your coordinates.

EkoTools uses [flight times from InFlight](research/flight-paths.md) and can estimate unfamiliar routes from the distances between stops. It remembers completed trips locally for this account in this client. The path, direction and Forever’s Frequent Flier bonus can affect the time. If there’s no estimate or the flight takes longer, the bar shows elapsed time. If you use **/reload** during a flight, the bar returns with the time spent loading included. Speed appears again after two fresh position readings. EkoTools only learns flight times from uninterrupted trips.

Choose **Move bar** to see a sample even with flight timing off. Drag the sample to save the position for this account. Right-click it to restore the default. **Undo** reverses the last move or reset. The live bar ignores clicks.

## EkoMaps

Open **/eko → EkoMaps**. Each feature starts off. Choose **Account** or **Character** for the switches and sliders. If you also use another map addon such as Leatrix Maps, Mapster or TomTom, choose which one should provide each feature. EkoMaps leaves its settings alone.

Type **/ekomap** to open the tools you’ve enabled. With only **Waypoints** on, the window shows a compact coordinate form and the [**Find nearest**](#find-the-nearest-service) buttons. In **Saved pins** and **Map guide**, a silver bar marks the selected row. Hover a row to read the full name, map and coordinates.

### World map

Turning on a world map feature styles the window and navigation controls. Use the pin at the top left for places and the gear for settings. The map and minimap coordinate switches each replace the corresponding Blizzard readout while active. World map coordinates also replace Questie’s title display. Your other addons’ settings and Blizzard’s coordinate and fade preferences stay intact.

The silver line marks the current map. Hover over a shortened name to see it in full. Use the down arrows to choose another map. The sliders open Blizzard’s map filters. When the blue circular arrow appears beside them, click it to reset the map filters to Blizzard’s defaults.

The quest list follows the map style. Click a silver plus to open a zone or a minus to collapse it. Search, scrolling, quest tracking and right-click menus work as usual. The game keeps its quest colors, count warnings and detail pages.

Turn on a world map feature or change **Window size** or **Window opacity** to use the window controls. They appear on the smaller map and hide during combat. Maximizing the map gives Blizzard control of the full screen.

- **Drag the middle of the title bar** to move the window. All characters on this account share its position. **Right-click the title bar** to reset the position.
- **Hold the left mouse button on the bottom-right triangle** and drag. The map resizes as you move, keeping the top left fixed. Release to save **Window size** in 5% steps from 75% to 130%. The tooltip shows which setting changes. The grip updates Account unless you already have a Character override.
- Move the window inward to leave room for a larger size. If the screen or quest log leaves too little room for the normal map, 100% means the size that fits. You can still drag inward to shrink it. A larger saved size returns when there’s room.
- **Undo** in settings reverses the last move, resize or position reset. Turning off all world map features and returning **Window size** and **Window opacity** to 100% restores the native window. EkoMaps remembers your position for next time.
- **Fade when moving** lowers **Window opacity** to at most 45% while you move.
- **Player and cursor coordinates** uses the map you’re viewing. A dash means the client has no position there. **Minimap coordinates** independently shows your current zone position.
- Click the **eye** at the top left to make unexplored areas blink blue. Dotted outlines mark the places to visit. Hover over an area to see its name near the bottom of the map. Some boundaries are approximate where [terrain data](research/map-art.md) is missing. Click again to turn highlighting off. The map remembers either choice when you reopen it during the same session.
- On Forever, **amber** marks unexplored areas you can skip for the zone achievement. Hover to see whether the area is [optional](research/map-art.md#optional-discoveries-on-forever) or you already have credit. For example, Misty Reed Strand can still be hidden after you get credit. Visit amber areas to finish revealing the map. The eye counts them as unexplored until you do.
- Hover over the **eye** to see the current map’s exploration checklist. Unexplored names appear first. A green check and a dimmer name mark each explored area. On Forever, look for **Optional** beside names that correspond to amber shading. The map’s original colors stay unchanged.
- Some [exploration objectives](research/map-art.md#achievement-objectives) can still be missing on a fully colored map. In Forever’s Stranglethorn Vale, check **Zul’Gurub** near **51.3, 17.6** outside the raid. In Tirisfal Glades, the small blue square marks the entrance to Undercity. In Azshara, **Timbermaw Hold** in the achievement refers to **Blackmaw Hold** near **38.9, 29.3**.
- A dimmed **eye** means there are no confirmed missing areas to highlight or EkoMaps can’t show exploration data here. Hover to see why. If EkoMaps can’t read an objective, check the named area in your achievements. The game awards exploration credit. A completed checklist stays available. Return to a supported zone with unexplored areas to resume your previous setting.
- **Reveal unexplored terrain** shows undiscovered areas in gray on [supported zone maps](research/map-art.md). Visit an area to reveal its normal colors and earn exploration credit. Other maps keep their original appearance.
- In Forever’s Eastern Plaguelands, the game [mixes up two areas](research/map-art.md#crossed-images-in-eastern-plaguelands). A visit to **Pestilent Scar** colors **The Infectis Scar** and the other way round. The eye and the gray terrain show the area you still need to visit.
- **Exploration guide** shows names as you hover. **Explored** appears only for areas the game reports as explored. Open **Map guide** to search the current map’s landmarks, passages and dungeon entrances. Scroll through the results or search by name. The guide follows the displayed map. A point you’ve started editing keeps its original map. Available landmarks vary by map and client.
- On Forever, **Exploration guide** also shows a zone’s [levels and fishing skill](research/map-zones.md). Hover over a zone on a continent map, or over an unexplored part of an open zone map. For example, Duskwood reads “Level 19–30” and “Fishing: 55 to start, 150 to catch every fish”. The level color shows how hard the zone is for your character. Poles and lures count toward the skill. The fishing values come from the original game, so Forever may differ. Some spots need more than their zone, such as Jaguero Isle in Stranglethorn Vale. Anything unknown is left out. Retail already shows levels on its own map label.

### The map in combat

The map looks the same in combat, whether it was already open or you open it during the fight. It keeps your style, window size, position and opacity. Icons, pins, coordinates, area names, the **eye** and the waypoint arrow keep working.

Changes wait until combat ends. The pin, compass and gear buttons are dimmed, and hovering over them tells you why. You can’t move or resize the window, edit pins, set a destination or change settings. Clicking a zone crossing doesn’t open the neighboring map. Blizzard’s own map controls work as usual.

If WoW blocks part of this in combat, only that part pauses during fights. It works again when combat ends.

### Travel

Open **/eko → EkoMaps → Icons**. Under **Travel**, turn on **Flight paths**, **Portals**, **Boats** or **Zone crossings** separately. All four start off. WoW Forever adds [**Dungeons and raids**](#dungeon-and-raid-entrances). Choose **Maps** to return to the other map options.

Once a world map feature is on, click the **compass beside the gear** on the map. The menu has the same switches as the **Icons** tab. Click a row to show or hide that category. A check means it is on. Hover to see which setting changes. The menu edits **Character** when you already have an override for that category and **Account** otherwise. Click outside to close the menu. If all world map features are off, the map returns to its original appearance.

On continent maps, hover over a boat to see the sailings from that harbor. Open the zone or city to find individual docks. On Forever, the three-stop loop lists the next two stops in sailing order. At Menethil Harbor, it reads “Southshore, then Auberdine”.

Hover over a silver marker to see its symbol and its name or destination near the bottom of the map. Travel symbols appear beneath quest objectives and shrink on continent maps. Flight points include neutral stops and those for your faction. Nighthaven’s appear only for druids. A crossing marks a road, bridge or tunnel toward another zone. Selecting a crossing opens the neighboring map without changing your waypoint or tracking. Zoom in to separate nearby markers. Your pins and active waypoint take priority at the same spot.

[Coverage](research/map-travel.md) varies by map and game version. A marker shows where to look. Check in game whether you can use the route. Other travel markers are for reference. Drag to pan and right-click as usual.

### Icon size

Drag **/eko → EkoMaps → Icons → World map icon size** to make the icons smaller or larger, from 75% to 200%. It starts at 100%. An open map changes when you release the slider. The size applies to every icon you turn on, including services and books. Icons on continent maps grow and shrink too, but stay smaller than those on zone maps. Larger icons take more room, so they can move further to clear one another in a crowded city. Minimap icons, saved pins and the waypoint keep their size.

### Icons on the minimap

The icons you turn on also appear around you on the minimap, with the same symbols and names. You don’t need to open the world map. Hover over an icon for its name. When several icons overlap, you see all their names. If the game has its own tooltip there, the names appear below it. Clicks, pings and zoom work as usual, also in combat.

The minimap shows icons from the zone or city you are in, within the range of your current zoom. An icon turns faint when you stand on it so you can still see your arrow. In dungeons and other places where the game hides your position, the icons disappear until you leave. Saved pins and the waypoint stay on the world map.

To keep the icons on the world map only, turn off **/eko → EkoMaps → Icons → Show icons on the minimap**. It starts on and is also in the compass menu.

### Dungeon and raid entrances

On WoW Forever, turn on **/eko → EkoMaps → Icons → Dungeons and raids**, or use the compass menu. It starts off. Open a zone or city map and look for a silver gate. Hover over it for the gate symbol and the name. A shared entrance such as Blackrock Mountain lists each dungeon inside.

The gate marks [the way in from the open world](research/map-dungeons.md), such as the farmhouse in Moonbrook for the Deadmines or the lift for Gnomeregan. The portal can be further inside. A gate can move slightly to clear a nearby marker. Raids without an opening date are left out. A marker does not check your level, keys or attunement.

Retail already shows entrances. Open the filter on the world map and turn on Blizzard’s own instance entrance option.

### Services, trainers and vendors

On WoW Forever, the **Icons** page has four groups at the top right: **Travel**, **Services**, **Trainers** and **Vendors**. The compass menu on the map has the same four groups as symbols. Hover over a symbol for its name. Every category starts off and has its own switch.

- **Services** has innkeepers, mailboxes, bankers, auctioneers, repairs, stable masters, battlemasters, spirit healers and meeting stones.
- **Trainers** has class trainers, profession trainers, weapon masters and crafting stations. Class trainers covers your own class, including pet trainers for hunters and demon trainers for warlocks.
- **Vendors** has reagents and poisons, food and drink, ammunition, trade goods, and bags and potions.

Open a zone or city map and hover over a silver symbol for its category and position. Profession trainers show the profession instead of the category. Crafting stations show whether it’s an anvil, a forge, a moonwell or an alchemy lab. You see what your faction can use. Neighboring NPCs of the same kind share one marker. In a crowded city, a symbol can move slightly to clear another one. Turn on only what you need to keep the map readable.

**Only my professions** starts on under **Profession trainers**. Once you know two primary professions, you see only the trainers for the professions you have. For example, a miner and blacksmith who hasn’t learned Cooking sees no cooking trainers. Riding trainers always show. With fewer than two primary professions, you see every trainer so you can still choose. The maps update when you learn or drop a profession. Turn the switch off in settings or the compass menu to see all trainers. If the game can’t tell which professions you have, EkoMaps shows them all. The switch also decides which trainers [**Find nearest**](#find-the-nearest-service) considers, even with **Profession trainers** off.

[Locations](research/map-services.md) come from the Questie team. If you also use Questie’s townsfolk icons, choose which addon should show them. A marker does not check your level, reputation or the vendor’s stock.

### Library books

On WoW Forever, open **/eko → EkoMaps → Icons** and turn on **Collectibles → Library books** below **Travel**. It starts off. You can also use the compass menu. EkoMaps has its own [38 book locations](research/map-books.md) and works without another addon. If you also use Library Books, choose which addon should show the markers to avoid duplicates.

Look for an open book on Kalimdor or Eastern Kingdoms. Hover over any book for directions to the pickup, even while the title is loading. Open the zone or city map for local coordinates. A book symbol can move slightly to clear a nearby marker. Its coordinates stay accurate. In the Barrens, the marker at **46.0, 36.3** leads to Wailing Caverns. Look opposite the instance portal inside the cave, before entering the instance.

**Hide collected books** starts on under **Library books**. Picking up a book hides its markers on the minimap and on both the full and windowed world map. The book stays hidden in your personal bank and after you turn it in. If you lose your last copy before handing it in, its marker returns.

Turn off **Hide collected books** in settings or the compass menu to see all locations. Hover to check this character’s progress.

| Symbol | Status | Meaning |
| --- | --- | --- |
| Red cross | Missing | You still need a copy. |
| Yellow exclamation mark | Collected but not turned in | A copy is in your bags or personal bank. |
| Green check mark | Completed | The game confirms the hand-in, even if you have another copy. |

EkoMaps reads the game’s item count without needing EkoBags. If it cannot confirm your progress, it keeps unconfirmed locations visible and shows **Unavailable in this context** when displaying status.

### Save a pin

1. Enable **Saved pins**. Middle-click a clear spot on the world map without modifiers, or open **/ekomap** and paste a coordinate pair like `42.5, 61`. You can also choose **Use my location** or select a place in **Map guide**.
2. Check the map name at the top. With the map closed, new points use your current zone. A draft keeps its original map as you browse. The circular arrow clears the form and switches to the displayed map.
3. Choose **Save pin** to keep the suggested name or type a new one first. With **Waypoints** off, Enter also saves a new pin. With both features on, Enter starts guidance for a new point without saving it. The silver button shows what Enter will do.

Pins are shared by all characters on this account in this client. Hover a pin for its symbol and name. Scroll through **Saved pins** or search by name, map or coordinates. Middle-click a saved marker or select its row to **Edit pin**. Change its name or position and click **Apply** or press Enter. **Remove** affects just that row. **Undo** reverses the last pin edit before another edit or reload.

### Follow a waypoint

Enable **Waypoints**. Middle-click a clear spot on the map or open **/ekomap** and paste both coordinates into the first field. Use Tab to move between the coordinates and the optional name. Press Enter or click **Start guidance**. The compass beside any saved pin or guide result starts guidance immediately.

Reopen **/ekomap** to see your current destination. Enter a new point and choose **Change destination** to replace it. **Stop guidance** beside the active destination leaves your draft intact.

The silver arrow appears above your character and turns as you turn, even when standing still. Point it straight up to face the destination. The caption shows the name or coordinates and straight-line distance. The arrow cannot plan around obstacles. A compass marks the destination on the map.

Use the layout icon in **/ekomap** to drag a sample. Right-click the sample to restore the centered position for this account. If WoW withholds your heading, look for a compass direction beside the distance.

The arrow also works for a destination in another zone of the same continent. The caption then names the zone. For a destination on another continent, or where WoW hides your position, the display gives the map name and coordinates instead.

| Command | Result |
| --- | --- |
| `/ekomap 42.5 61` | Follow a point on the displayed map, or in your current zone with the map closed. |
| `/way 42.5 61 Camp` | Follow Camp in your current zone, even while viewing another map. The name is optional. |
| `/way Elwynn Forest 42.5 61 Inn` | Choose a zone by its name in your game language. A unique partial name also works. |
| `/way #37 42.5 61 Inn` | Choose a map by its numeric ID. Use the ID for your client, especially if several maps share a name. |
| `/ekomap nearest flight` | Follow the [nearest flight master](#find-the-nearest-service). Forever also has `inn`, `repair`, `mailbox`, `trainer` and `profession`. |
| `/wayb Return` or `/wayback Return` | Set your current location as the destination. |
| `/way list` or `/way arrow` | Print your destination locally. `/way local` checks only your current zone. |
| `/ekomap clear`, `/way arrow clear`, `/way arrow remove` or `/way reset all` | Stop guidance. You can also click **Stop guidance**. |
| `/way reset away`, `/way reset #37` or `/way reset not #37` | Stop only for a destination outside your zone, on the specified map or outside that map, respectively. Zone names work here too. |

Coordinates run from 0 to 100. Both `42,5 61,2` and `42.5, 61.2` work. Use up to 48 plain characters for a name.

With Waypoints on, EkoMaps uses free shortcuts only. Type `/ekomap help` to see yours. It accepts TomTom’s `/way`, `/tway` and `/tomtomway` syntax for one destination. EkoMaps also accepts `/waypoint`, `/tomtom 42.5 61` and `/tomtom way 42.5 61`. Bare `/tomtom` opens EkoMaps settings and `/tomtom help` prints help when EkoMaps owns the command. If you use TomTom, its commands stay with TomTom. Use `/ekomap` for EkoMaps.

Each destination replaces the last. The arrow keeps working in combat, but you can only set, change or clear a destination outside combat. Reloading or turning Waypoints off ends guidance. Clearing a destination leaves saved pins, tracked quests and Blizzard’s waypoint intact.

### Find the nearest service

With **Waypoints** on, open **/ekomap** and choose a button under **Find nearest**. The window closes and the arrow points to the closest place you can use on your continent, even in another zone. The caption then adds the zone. Every map icon can stay off.

| Button | Command | Finds |
| --- | --- | --- |
| **Flight master** | `/ekomap nearest flight` | A neutral flight point or one for your faction, whether or not you’ve discovered it |
| **Innkeeper** | `/ekomap nearest inn` | An innkeeper |
| **Repair** | `/ekomap nearest repair` | A vendor who repairs |
| **Mailbox** | `/ekomap nearest mailbox` | A mailbox |
| **Class trainer** | `/ekomap nearest trainer` | A trainer for your class, without pet and demon trainers |
| **Profession trainer** | `/ekomap nearest profession` | A profession trainer, without riding. Follows [**Only my professions**](#services-trainers-and-vendors). |

Retail has the flight master only. The other five use the [service locations](research/map-services.md) for WoW Forever from the Questie team.

**The distance is a straight line. It ignores mountains, water and roads**, so the closest place can take longer to reach than one farther away. Another continent is never searched, even if a boat goes there.

The commands also work in a macro and with `/way` and the other shortcuts you have, except `/wayb` and `/wayback`. Type `/ekomap nearest` for the words your game version knows. EkoMaps searches only when you click or type, outside combat. If it finds nothing or the game hides your position, it tells you why and keeps your current destination.

## EkoSocial

Open **/eko → EkoSocial** and turn on the interactions you want. All four switches start off. Choose one **Response mode** for all enabled interactions. You can change the mode or any switch for just this character. Party and raid members are excluded. You can still thank someone outside your group.

- **Ask** (default) previews a personalized public emote. Click **Send emote** or use its [key binding](#key-bindings) to send. Close with the X or Escape, or ignore it for eight seconds.
- **Automatic** immediately requests WoW’s built-in public thank-you for buffs, resurrections and gifts, or congratulations for a level-up. It skips the preview and confirmation. It leaves your target alone.

When you upgrade, each switch keeps its previous On or Off state. If every enabled interaction used Automatic, you keep Automatic. If any used Ask, all enabled interactions use Ask.

Each interaction has its own trigger.

- **Thank players for buffs** recognizes new individual buffs. In Ask mode, when Aldric gives you Blessing of Kings, you’ll see `/e casts Blessing of Gratitude on Aldric.` Return a recognized buff to Aldric and the preview closes. Refreshes, passive auras, world buffs, group spells and buffs already present at login are skipped.
- **Thank players for resurrection** offers thanks when you accept a named resurrection and return to life. When grouped, a name alone is insufficient to identify an outsider.
- **Thank players for gifts** looks for a completed trade in which you received items or gold and gave nothing. Choose Ask if you want to distinguish gifts from payments or loans.
- **Congratulate on level-up** watches nearby friendly players while targeted or visible on a nameplate. It needs to see both the old and new levels. It never turns on nameplates.

Both modes share a limit of one preview or automatic response every 15 seconds and one per person in ten minutes. Dismissed previews count. Combat, death, leaving the world, changing the mode or turning off the interaction cancels its preview. No messages are queued.

The client must expose the relevant spell, player and event. Some ranks, returned buffs and nearby level changes can go undetected. The addon never whispers and cannot confirm delivery. If WoW blocks a request, EkoSocial stops sending for the session. See [supported spells and client limits](../EkoSocial/README.md).

## EkoMinimaps

Open **/eko → EkoMinimaps**. Every option starts with Blizzard’s look, and you can choose differently for one character. To move or resize the minimap, use Blizzard’s Edit Mode.

- **Square minimap** shows the corners the round map hides, with a thin silver edge. The map stays round while **Rotate Minimap** is on in Edit Mode. Clicking a corner doesn’t ping, because Blizzard only accepts pings inside the circle. Blizzard’s round quest area rings can still appear.
- **On Retail, type /reload after turning Square minimap off.** You get a round map right away, but only a reload fully restores Blizzard’s own.
- **Zoom out after** returns to the widest view 5, 10 or 20 seconds after your last zoom.
- **Addon buttons** offers three choices. **Always show** leaves them alone. **On hover** shows them while you point at the minimap. **In addon menu** lists them in Blizzard’s addon menu beside the minimap, where left- and right-clicks work as before. New entries wait until combat ends.
- **Zone, clock and tracking** hides the zone bar, clock, calendar, tracking and addon menu until you point at the minimap. Mail and queues stay visible. A clock alarm or an unanswered calendar invite shows its button. The addon menu stays while it holds your buttons.
- On Forever, **Day and night dial** hides the dial until you point at the minimap. On Retail, **Expansion button** does the same for that button, and an alert brings it back.

Addon buttons only covers buttons made with LibDBIcon, a library most addons use. Buttons you hid in an addon’s own settings stay hidden. The silver **E** always stays on the minimap unless you hide it in **General**. It follows the edge of a square map, whichever addon made it square.

If another addon already sets the minimap’s shape, EkoMinimaps leaves it alone and names that addon at the bottom of the settings. If you use another minimap addon, choose which one controls each part.

## Diagnostics

Open **/eko → General → Diagnostics** or type **/eko errors** outside combat. This built-in viewer works with EkoSystem alone. If a guarded feature fails, EkoSystem stops the affected operation and reports the problem in local chat. Other features can keep running. Reloading the interface lets a stopped feature try again.

- Use the arrows to browse the 50 most recent distinct EkoSystem errors and blocked actions. Repeats update the count. History stays on this device for your account in this game client. WoW saves it on a normal logout or **/reload**.
- Each report starts with what happened: the module, the blocked function or kind of error, the time and whether you were in combat. It can also name the bag slot and item under your mouse, a spell waiting for a target, an item on the cursor and which common windows were open. If WoW doesn’t name a function EkoSystem knows, the report says so.
- **Details** lists the version, client build, language and available file and line numbers from EkoSystem and Blizzard’s interface. For a blocked click on a bag slot, **Slot taint** names the first part of that slot WoW marks as changed by an addon. This is a clue, not proof of the cause.
- Choose **Copy report** to select the text, then press **Ctrl+C** or **Cmd+C**. Review it before sharing. EkoSystem saves item IDs, bag slots and window types, never character names, chat or other addons’ names. It sends no reports.
- **Debug mode** starts Off. Toggle it here or with **/eko debug** before reproducing a problem. Future reports can include a longer call stack and up to ten different recent EkoSystem operations, each with a count. Turn it off again when finished.
- Choose **Clear errors** or use **/eko errors clear** to remove the error history. Use **Undo** in **/eko** before another edit, reload or logout to restore it.

The viewer closes in combat. Errors from other addons, early loading failures and code outside the guarded operations can still reach WoW’s normal error handler.

**/eko help** lists available commands and aliases in your current language, including commands supplied by loaded modules. **/eko status** prints the versions of EkoSystem and loaded modules. Use **/dump GetBuildInfo()** for the game build and interface version. Capture any blocked-action message. The affected module stops requesting that action for the session.
