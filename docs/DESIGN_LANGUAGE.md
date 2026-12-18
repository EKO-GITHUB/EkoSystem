# EkoSystem design language

**Required for every module, including future modules.** EKO reviews changes to this standard. A player must be able to recognize a control, read its value, predict its effect and find the way back in any EkoSystem screen.

Use [EkoUI widgets](../EkoUI/Widgets.lua) for all EKO-owned visuals. In the examples below, `W` means `EkoSystem.Widgets`. When a pattern is missing, add it there with a test and update this document in the same change. A module must never fork a widget, hard-code a local theme or change a Blizzard global font, texture or color table. Preserve native item, spell, money, keybinding and secure action visuals where the game owns their meaning.

## 1. Identity

<img src="../art/EkoSystem.png" alt="Silver E with a four-point star" width="72"> <img src="../art/EkoBags.png" alt="Satchel with a star clasp" width="72"> <img src="../art/Merchant.png" alt="Silver coins" width="72"> <img src="../art/EkoTools.svg" alt="Silver wrench and star" width="72">

Midnight blue grounds the interface. Silver marks the active choice. A four-point star is the recurring detail. Use one icon per heading, launcher or module tab. Keep play space quiet. No animated glints, idle glow, decorative borders, repeated logos, full-screen shading, gradients behind text or sound on hover.

Use **EkoSystem** for the suite and **EKO** for the creator. Use the exact stable module name in AddOns, navigation and messages. The E belongs to the suite. Give each shipped module one distinct silhouette. Use familiar game icons for items, abilities and effects. A missing icon must fall back to a safe symbol or disappear. A reused row must never show the previous item’s icon.

| Surface | Icon contract |
| --- | --- |
| AddOns | One 64 × 64 TGA per entry, inspected at 20 × 20. Use the exact parent group `EkoSystem` and a searchable, unbroken silver title. |
| Minimap | One suite launcher. A 22-unit E within a 24-unit square target. On hover, the 1-unit silver rim expands outward to a 3-unit white rim. Keep the hit area fixed and clear the highlight on leave, drag or hide. No extra minimap buttons per module. |
| Dialog | One 32-unit icon at (16, 12). Use the task symbol for a focused dialog. |
| Navigation and launcher buttons | Sidebar uses 24-unit glyphs in 52-unit rows, or 44 units for inactive entries. Other text buttons use 20-unit icons and reserve 30 units before the label. |
| Inventory strip and item rows | 24-unit icon. Keep the item name, count and price readable without the image. |

For a new glyph, center one bold silver silhouette on midnight, occupy about 80% of the square and leave open gaps between strokes. Use one star motif and minimal shading. Check it at actual size before adding detail. Keep originals and provenance in [art](../art/README.md). Use opaque 24-bit TGA exports for AddOns and launcher artwork. For settings, draw every symbol on a 24-unit grid using the same 1.85-unit stroke and round joins. The shared uncompressed 32-bit TGA sheet carries a white mask with an alpha channel so symbols blend into any control.

## 2. Color, text and accessibility

| Shared token | sRGB | Required use |
| --- | --- | --- |
| `W.ink` | `#081427` | Opaque dialog background and type on bright fills |
| `W.panel` | `#10203A` | Shared setting groups and inset panels |
| `W.surface` | `#142746` | Resting controls and selected navigation |
| `W.raised` | `#284367` | Hovered controls and single dividers |
| `W.accent` | `#CFDEEF` | Silver rule, selection, primary action and brand |
| `W.white` | `#F3F7FF` | Normal text and icon hover rim |
| `W.override` | `#92CBFF` | Override edge, breadcrumb and reset icon |
| `W.muted` | `#C1D2E8` | Secondary labels, scope source, help and prices |
| `W.warning` | `#FFD18A` | Caution and conflict text with an explicit reason |
| `W.roles` | Tank `#9CCAFF`, healer `#C8BFFF`, damage `#FFB0BA` | Role preview and a narrow identifying accent only |

Use dark lettering on silver and role fills. Use white, silver or muted lettering on dark fills. Aim for at least 4.5:1 for readable text, including small labels. Always pair status color with words, shape or position. Never infer a class, role, danger level, dispel type or selection from hue alone. Preserve the client’s colorblind cues. Player-selected role accents must leave warning and gameplay semantics unchanged.

| Text | Shared font | Layout |
| --- | --- | --- |
| One panel title | `W.font.title` · GameFontNormalLarge | Single line, left aligned, 32-unit box |
| Labels, names and actions | `W.font.body` · GameFontHighlight | Left align names, center button verbs, right align comparable amounts |
| Source, count, brief hints | `W.font.small` · GameFontHighlightSmall | Secondary only. Never shrink critical instructions or a sale amount. |

Use the client’s localized font faces and UI scale. Start with 19 units for headings, 15 for body and 14 for secondary text. General may override the face and body size across the suite. Support 12–20 for body, add four units for titles and subtract one for secondary text with a floor of 12. Use a collapsed font dropdown. Render up to nine names in their own faces. Use `W.Scrollbar` for longer lists, with a draggable silver thumb, one row per wheel step and the selected face in view on opening. Refresh hovered details as rows scroll. Keep a separate localized preview, with Cancel and Apply beside it. Close lists and release their mouse targets on tab change, search, combat or dismissal. Apply only to EKO-owned widgets and retain Undo. Hide Default when the displayed face and size are already the client default and 15. Remove shadows and outlines on EKO controls, especially on silver selections. Do not bundle a Latin-only font or convert text to artwork. Use sentence case and short, concrete verbs. **Keep**, **Remove**, **Apply** and **Undo** each mean one thing. A destructive action must name the affected selection. **Sell shown** includes the visible page value. Avoid all caps, exclamation marks, unexplained abbreviations and raw API errors in the main UI. Put diagnostics in status output or the error log.

Every player-facing phrase lives in its owner’s locale table. Translate the whole sentence with stable format arguments. Leave names, slash commands, IDs and key tokens intact. Use native money formatting. Reserve extra width for translations, wrap explanations and preserve action labels. If a data label must truncate, provide its full text on hover before shipping. Test long German, French and Russian strings and Korean, Simplified Chinese and Traditional Chinese glyphs. Never abbreviate by byte count.

## 3. Geometry, panels and gameplay frames

Use UIParent logical units. Start with a 4-unit rhythm, 8 between related groups, 16–18 at the panel edge and 1-unit dividers. Optical centering and tight repeated rows may use 2-unit adjustments. Use square edges and opaque fills. Let the midnight background reach the top edge of each panel without a decorative strip. Avoid stacking outlined boxes. Align content to columns, including empty and error states.

- **Dialogs** use `W.Panel` at DIALOG strata. Start centered, clamp to screen, allow left dragging, scale down to leave a 16-unit screen margin and register Escape. The top 52 units hold the icon, title at x = 56, optional right-aligned context and a 32-unit X with a localized Close tooltip at the right edge. Close cancels pending previews. Never hide a consequence behind a tooltip.
- **Settings** follow the 1032 × 704 reference in [Settings.lua](../EkoUI/Settings.lua). Fit within UIParent with 16-unit margins and up to 115% scale. Recalculate for display and UI scale changes. Keep the title, client context, global search and X in the header. Start the sidebar at (16, 72) with General followed by loaded modules, then gray inactive entries with a status. Sidebar glyphs come from core assets so they survive a missing module. Group unavailable items by status under a single heading each. Fit ten entries by stacking full-height buttons with 32-unit headings. Use the shared 512 × 256 sheet with eight columns and four rows through `W.Glyph`.
- **Content** starts at x = 236. Put the module name, scope selector and Undo above up to eight 48-unit rows. Use up to three 36-unit section headings with one shared line icon each and an 8-unit gap between groups. For nine settings, use 44-unit rows and 6-unit gaps between groups. Reserve the bottom strip for contextual help. Warnings take priority. Hovering a setting must never cover another setting. Use Account as the baseline. Account edits and inherited rows use a single label. Mark narrower overrides with a blue edge and a breadcrumb drawn with `W.Breadcrumb`. Use a texture for the chevron so it works with any font. Keep the scope’s value in the control. When a narrower scope wins, include its effective value in the path. Boolean switches show the translated state and move the thumb from left to right. Use `W.Slider` for stepped ranges. Show the value and its unit beside the track. When available, keep Automatic at the left endpoint. Commit a drag as one edit on release. The General launcher switch uses the compass symbol and remains available with no feature modules.
- **Window focus** follows opening and clicking, including child controls. `W.Panel` tracks dialogs automatically. Use `W.TrackWindow` for the styled bag cover and its native slots. Only suite dialogs behind EkoBags temporarily use LOW strata. Restore DIALOG when raised above the bags or when the bags close. Use `W.FocusWindow` when a shortcut targets an already visible window. Never steal focus during data or layout refreshes.
- **Search** indexes the active locale’s module labels, scope names, options, possible choices, hints and availability. Match literal terms case-insensitively and prioritize direct label matches. Left-align each result with its matching symbol. Refresh its icon and inactive state on reuse. Page results, support Enter to jump and Escape to clear, and highlight the destination. Never run a gameplay action from search.
- **Settings actions** use a localized title and a single button in the normal control column. Search jumps to the row. Only a button click opens the associated tool. Omit the switch, override marker, inheritance path and reset arrow. Disable the button during combat, preview or an unavailable scope or module.
- **Diagnostics** opens from the General footer or **/eko errors**. Keep the module, count, navigation arrows, page number and report actions in fixed positions. Use the shared `W.ReportBox` with a scrollable multiline field, local selection and a visible keyboard copy hint. Only an explicit copy request selects the whole report. New arrivals preserve the selected record while it remains available. Disable copying and clearing when empty. Release keyboard focus and close on Escape or combat.
- **Keyboard shortcuts** start unassigned under WoW’s **Settings → Key Bindings → EkoSystem**. Give each action a localized name and declare it in its owning addon’s `Bindings.xml`. Let WoW handle capture, conflicts and saved keys. Never intercept keystrokes or assign keys from profiles, reset or Undo. Ignore input while typing, in combat or when the owning module is inactive.
- **Junk badges** use `W.JunkBadge`, a 13-unit silver bin on midnight inset one unit from the slot’s top right. Leave the native coin, item count, search shading, tooltips and drag targets intact. Hide the badge when search filters the item out.
- **Review lists** follow the 784 × 510 [merchant dialog](../EkoMerchant/Review.lua). Keep the heading, tabs, total, row actions, pagination, primary action and status line in fixed positions. Use up to eight 32-unit rows with 2-unit gaps. Align localized actions from the right. Put Reset last on Bags and both saved lists. Explain the effect on learning and gray items in the status line. The sale tab keeps its single Keep action. The header shows the overall count and eligible value. The sale button shows only the page value. Empty and loading text occupy the list area. Give Refresh a dedicated position so a second click cannot sell a new page.
- **Attached controls** follow their native parent, hide with it and leave its hit areas intact. Use a 36-unit strip, 4-unit gap and 28-unit minimum action height. Never move a native panel to make room.
- **Bag drop targets** use three 36 × 36 `W.DropTarget` buttons with centered icons and at least 4 units of clearance from each other and the inventory. Stack the bin (Set as junk) above the check mark (Set as NOT Junk) beside the upper left. Place the circular arrow (Reset) separately beside the lower left. Show the localized action name and instructions only on hover. Keep the buttons the same size across fonts and languages. Accept a drag release or a left-click with a carried item. Show the targets outside combat only with Auto-sell junk on. Fall back to a free edge and hide controls that cannot fit without covering each other or the bags.
- **Full bags** use a separate 36 × 36 `W.BagAction` with the warning triangle in `W.warning`. Place it below the upper pair or on a clear edge, preserving the three rule targets and their gaps. Show it independently of selling when regular bags are full and open outside combat. A left-click with an empty cursor opens a `W.Panel` with the item icon, full name, native vendor value, permanent loss warning, Cancel and Delete item. The triangle and confirmation never accept a drop. Require a deliberate left press and release on the visible confirmation. Close, Escape, combat and inventory or rule changes cancel the selection.
- **Native window backgrounds** use `W.Underlay` on a negative BACKGROUND sublevel below native text. Stage these textures hidden, anchor to the original host and reuse them. In EkoMerchant use ink for the window, panel for the inset, surface for items, filters, tabs and currency areas, and one silver rule below the native title. Keep Blizzard’s portrait, fonts, active tab, hover effects, item quality and purchase warnings. Restore decorative artwork without changing control visibility, scripts or input.
- **Merchant stock** uses the shop inset below the native filter. Place a 320-unit `W.Search` above five single-column rows on a 52-unit pitch. Use `W.Scrollbar` for longer lists. Align the 24-unit item icon, quality-colored name, bundle quantity and limited stock. Right-align native money and up to three alternate costs. Show warnings on the icon and refresh the full item or cost tooltip as rows move. Replace paging only on the Merchant tab. Leave the header, tabs, filter, repair, buyback, currencies and separate review controls clear.
- **Live character and account banks** match the carried bags. Use one ink `W.Underlay`, a 24-unit bank glyph at (16, 10), the localized title at (50, 6) and a 32-unit X. Leave the portrait and title rule out. Use `W.SearchSkin` across the window with an 8-unit gap before the native sort button. Keep the selected Retail tab name in the header. Use a single raised divider above the coins and another above Forever’s bag sockets. Retain native locks, price colors, confirmation prompts and tab navigation.
- **Native buttons** can use `W.ButtonSkin(button, symbol)` for a mouse-transparent face. Use `"close"` for the shared X, a glyph name for a 32-unit action or omit the symbol for a 28-unit text button. Call `face:Apply(text, width)` with the current localized verb and usable width. Hide the face and restore the original art on release. The native button owns input, enabled state and gameplay tooltips.
- **Bank grids** fit the current page inside the original window. Start with the bag grid’s 42-unit pitch and keep slot size at or above 80%. Use `W.Slot` in place of ornamental slot backgrounds and rims. Preserve native icons, quality borders, stack text size and search shading. Use one `W.CountSlot` after the last item in **+ Count**. Keep the guild emblem, panel inset, title rule, access text, tabs and logs clear. Retain Blizzard’s desaturated layout on locked guild tabs.
- **Money tooltips** use `W.ShowMoneyTooltip` on the native coin buttons. Show only the total and character balances. Put the current character first, list the rest by descending balance and align native money strings on the right. Use `W.CharacterName` for native class colors. Keep realm labels and names without a known class in the usual silver or muted text.
- **Saved bank** uses a bank building immediately left of the settings gear in the bag header. Both use a 20-unit glyph in a 32-unit square ghost button with 6 units between buttons. Show only the localized **Bank** tooltip on hover. End the title drag area 4 units before the button. In the dialog keep a warning icon, amber edge and explicit read-only instructions above every state. Give `W.Search` a localized placeholder as its last argument for a local filter. Use `W.Scrollbar` for nine 36-unit rows with a 24-unit item icon, full name on hover, right-aligned quantity and no item actions. Keep the save time below the list.
- **World map terrain** uses `W.MapTile` and `W.SetMapTile` for desaturated previews at 55% opacity behind the normal artwork. Match the native edge crops. Pass no file ID to clear a tile. Keep all terrain mouse-transparent.
- **Gameplay frames** use a stable anchor and grow in one stated direction. Keep target, cast, resource and aura positions predictable. Place names above secondary values. Align numbers to a shared edge. Use a narrow rule or distinct outline for emphasis. Preserve native spell art, cooldown sweeps and protected click areas. Keep unrelated overlays mouse-transparent. No dialog strata or repeated branding in combat displays.
- **Progress bars** use `W.ProgressBar` at a fixed top anchor. Wrap the destination above the time on midnight. Pass an optional value to `bar:Layout(title, detail, value)` to show ground speed in silver at the right edge of the time row. Keep 12 units between the two labels. Omit an unavailable speed and let the time use the full width. Grow the 6-unit silver fill from left to right on a raised track, up to 400 units wide. Hide the track without a known duration. Keep the display mouse-transparent. Only a separate, explicitly opened sample accepts placement input.
- **Placement** must survive UI scaling and resolution changes without covering the player or pushing controls off screen. Let players move and reset custom gameplay groups outside combat. Preview with sample values. Never activate real gameplay actions during placement.

## 4. Interaction rules

The shared components follow [shadcn/ui’s approach to composition](https://ui.shadcn.com/docs) and its [paired surface and text colors](https://ui.shadcn.com/docs/theming). EkoUI owns the Lua implementations. The design and motion guidance comes from [Emil Kowalski’s skills](https://github.com/emilkowalski/skills/tree/82d613b20ae1ef6e8c1951232d8f8edabf784f95/skills), particularly `emil-design-eng`, `animate` and `interrupt-ui`. No browser runtime or additional addon is required.

### Composing controls

Use `W.Field(parent, x, y, width, limit)` for a 38-unit single-line input. Place a permanent localized label above it. Escape and dismissal clear focus. Use `W.Search` for filters.

In the [places dialog](../EkoMaps/Panel.lua), group the fields and enabled actions on one inset. Keep them fixed while the six result rows scroll with `W.Scrollbar`. Collapse the results area for waypoints alone. Give guide entries the full row. Keep coordinates in a separate right-aligned column and show full names and locations on hover. Use a dark selected row with a silver marker. Reserve three lines below the list or form for translated instructions and warnings.

Use `W.GroupRow(parent, x, y, width, height, divided)` to group related fields. Set `divided` on each row after the first for a 16-unit inset divider. Use `W.Separator` between regions. Keep the dialog and module names at title size. Use `W.Section` for the quieter icon and body-size group heading. For a switch with an explanation, use `W.SwitchRow(parent, x, y, width, symbol, label, hint, change, divided)`. Update the returned row with `row:SetHint(text)` and `row.toggle:SetValue(value, enabled)`. The title and up to two lines of help center together within 76 units.

Choose a variant by purpose. `W.Button(...):SetVariant(name)` and `W.Action(parent, x, y, width, height, symbol, label, click, variant)` share the same `W.theme` pairs. Call `button:SetState(selected, enabled)` for the current state. Keep custom behavior in the click callback. Add tooltip and input handlers with `HookScript` so the shared press and cleanup handlers still run.

| Variant | Use |
| --- | --- |
| `primary` | One ready action per task, such as Apply or Copy report. Silver when enabled, quiet when unavailable. |
| `secondary` | Default for an ordinary button, including Cancel and Refresh. |
| `ghost` | Close, reset and other low-emphasis actions on a dark background. Keep the full target when the resting fill is hidden. |
| `tab` | Navigation among peers, including scopes and review tabs. |
| `item` | A full-width entry in a menu or search results. |
| `field` | Inset selection and stepping controls on a panel. |
| `destructive` | Delete item and Clear errors. Use a warning label and state the consequence. Retain all action-specific safety checks. |

Use selection for a persistent choice. A primary action gets its emphasis from availability. For example, the ready state for `Apply` can be expressed independently of the current selection.

```lua
local apply = W.Button(parent, x, y, 170, 38, L.apply, commit):SetVariant("primary")
apply:SetState(false, valid and hasChanges)
```

### Feedback

| State | What the player sees and what code may do |
| --- | --- |
| Rest and hover | Surface becomes raised on hover. Icon-only controls get a brighter rim and a localized tooltip. Hover must never commit a change. |
| Press and focus | A left press changes the fill in place. Release, leave, disable and hide clear the press. A silver underline marks the focused search or report field and the open font list. Preserve Escape and native selection. |
| Selected or ready | Silver fill, ink label and a 3-unit leading marker. Use an explicit state label or a clearly scoped action. Preserve hit area and position. |
| Disabled | Dim to 72%, block clicks and explain unavailable context, combat or missing capability nearby. Hidden controls cannot accept clicks. |
| Preview | Show the affected module, role and binding. Apply commits only that module. Cancel, close, combat or a context change discards preview. Undo restores the previous settings edit. |
| Waiting or stale | Say what is missing or changed. Keep uncertain items out of totals. Suppress the sale action until review is refreshed. Never advance a page under the cursor. |
| Conflict or failure | Identify the other addon and suggest the relevant switch. Let the player decide. A failed component releases its UI and listeners and leaves the remaining modules usable. |

On first install, show the suite launcher and leave Blizzard’s layout, gameplay and bindings intact. AddOns controls whether a module loads. EkoBags defaults to disabled and uses AddOns as its only activation control. EkoMerchant automatically styles the shop and buyback tabs while enabled. Its sale workflows require separate opt-ins in `/eko`. Dragging the minimap E moves it around the rim. Left- and right-click both toggle settings. Only a left drag moves the launcher. Persist position and visibility per client account. Keep `/eko` and the Settings entry usable if the launcher is hidden.

A module must declare its relevant scopes. For EkoBags, EkoMerchant and EkoTools show Account and Character only, without role preview. For role-aware modules resolve each field in order from account → role → class → specialization → character → character slot or loadout → exact build. Later overrides win. Show the selected scope and mark exceptions with the winning path. Show a reset arrow only when clearing a local override changes the displayed value. Compare Account with the option default and narrower scopes with their inherited value. Keep explicit choices and their breadcrumbs when values match. A missing identity disables that scope. Talent edits preserve slot bindings. Exact-build matching is explicit. Never change talents, bindings or another addon’s state.

Only the opt-in Quick sell workflow may sell automatically, once per merchant opening. Inventory movement is limited to Blizzard’s bag sort and, with Sort on opening enabled, packing keys in physical order within the enabled keyring. EkoMerchant may request deletion of one verified gray item only after the player confirms its name and value with regular bags still full. Preserve Blizzard’s prompts. Never automate deletion, posting, visible chat transmission or other irreversible actions. Skip unsafe openings without a delayed retry. Cancel further key moves on close or interruption. Undo applies to settings, never physical inventory changes. Recheck context before each action. Stop on blocked actions and respect combat restrictions. No bypasses.

In By bag, keep eligible headings visible even when empty slots are hidden. Reserve 40 units at the right of each such `W.InventoryHeading` for a 32 × 28 sliders action. Use silver fill for active assignments and list them on hover. Open one movable `W.Panel` with the bag number, name, icon and a `W.Switch` per localized item type. Close it when the bag changes, the inventory closes, combat begins or the layout combines bags.

General → Update notifications defaults to On. Preserve an explicit Off and exchange version numbers with guild, party and raid members only while enabled. Use a single local chat line outside combat and a quiet 24-unit `W.UpdateIcon` six units after the measured settings title. Its tooltip names the available version. Reserve space before the client label and keep the icon visible across tabs and searches until the installed version catches up or the player opts out.

Prefer event-driven updates. Pool repeating rows. Clear stale state when recycling, close owned tooltips and cancel outstanding work when hidden. Per-frame scripts are allowed only during a drag, an active switch transition or an approved time-sensitive display. Do not poll while idle.

**General → Switch animations** defaults to Off for each client account. When enabled, clicking a switch slides only its thumb over 140 ms with ease-in-out timing. The value, track, localized state and action change immediately. Keep keyboard navigation, dialogs, drag releases, inventory changes, sales, prices and gameplay displays immediate.

`W.Transition(owner, W.motion.feedback, draw)` returns a function that takes a numeric target and an optional animation flag. Call it once without the flag to establish the position. Pass true on a direct switch click. A reversal starts from the last drawn position. Pass false for a programmatic change or to settle before reusing a control. The owner must be an EKO frame. Draw only the affected artwork. Never move a hit target or trigger an action from a draw callback. Hiding the owner settles its transition. Opting out, combat entry, reset and Undo settle all active transitions. The shared clock detaches when idle.

## 5. Rules by module

These requirements apply as each module ships. EkoUI, EkoBags, EkoMerchant, EkoTools and EkoMaps ship together.

| Owner | Required treatment |
| --- | --- |
| EkoUI | Own tokens, shared widgets, one minimap launcher, status, scope/source display and preview lifecycle. Keep navigation usable with zero feature modules. |
| EkoFrames | Name, health and resource in that order. Distinguish focus, target, range, dead and disconnected states with an additional symbol or text. Keep raid cells aligned and stable. |
| EkoPlates | Prioritize the target with a distinct outline. Anchor casts consistently below names. Preserve world visibility and respect restrictions on friendly plates. |
| EkoBars | Even square cells, binding top right, charges bottom right and native cooldown sweep. Preserve secure clicks, paging and the player’s bindings. |
| EkoAuras | Separate helpful and harmful rows. Use a shape or label for dispel cues. Keep duration and stack count in different positions. |
| EkoBags | Follow the satchel with `EkoBags - Character Name` on one line. Apply the class color to the name only, leave eight units before the bank button and show the full title on hover. Use the satchel and title strip for left dragging and right-click position reset outside combat. Keep the saved position account-wide. Leave the settings gear immediately left of the X. Use a full-width midnight search field and a 42-unit slot pitch at 100%. Scale only the grid and its slots. Keep text and controls at their usual size. Use one column count for every group. Keep free space and native money in the footer. Show the manual sort icon at the left of the footer only when sorting on open is off. Below 452 units wide, give money a separate line if the count or sort icon is visible. Preserve button identity and native tooltips. Use `W.InventoryHeading` with the native 24-unit bag icon beside each group name. Omit the icon and its inset when unavailable. Distinguish display order from physical movement. Show empty drop targets as dark tiles with a single quiet rim. For + Count, show one `W.CountSlot` tile at the end of each group with free space. Match the current slot size and center just the plus sign and count on one line. Show the localized description on hover. The tile never accepts items. Reveal real slots while dragging and restore all native art on reuse or disable. |
| EkoMerchant | Use the silver coins and one Trash settings section. Keep rule management available away from merchants and with sales off. Show count, name, amount and Keep for each eligible review stack. Distinguish Mark junk from Sell shown. Display saved rules by ID even without a carried copy. Sell a reviewed page only on click. Label Quick sell as automatic and explain when it runs. Keep a manual button with the current count and total within the same visit limit. Default Quick sell, equipment inclusion and learning to Off. Explain the five-visit threshold and announce each learned rule in local chat with a way to reverse it. |
| EkoCooldowns | Use the same icon, count and time placement as bars. Show only permitted timers. Mark unavailable information clearly and avoid duplicate alerts. |
| EkoChat | Preserve native links, channel colors and copy behavior. Keep the input field distinct. Filters are reversible and never send a message. |
| EkoMaps | Use the pin silhouette. The map button opens tools or settings. Keep native controls and click targets clear. Place each mouse-transparent pin at its center, with a compass for the destination. Use the shared progress display without its track for direction and distance. Keep window size, opacity, movement fade, both coordinate displays, terrain preview, exploration guide, pins and navigation independently reversible. |
| EkoTools | Use the wrench with Travel and Dialogue groups. Both switches start Off. Flight paths controls both the estimated time in the native tooltip and the in-flight bar. Give InFlight a small credit in the settings footer. Keep help and warnings higher priority. Use a draggable sample with right-click reset for account placement. Use the speech bubble for Dialogue. Explain the single choice, Shift bypass and existing auto-sell preference in the help for Auto-open NPC services. Keep the two utilities independent. |

A new module must add its row here, define ownership and independent opt-outs, supply a recognizable glyph, and pass the same checks before inclusion in the ZIP.

## 6. Review gates

1. Run `python3 tools/package.py --check` and the [Lua harness](../tests/run.lua). Packaging rejects direct font, texture and color calls outside Widgets, missing locale keys, inconsistent AddOns metadata and invalid exports. It cannot judge clipping, usable contrast or behavior in a real client.
2. Provide the affected screen in its normal, selected, disabled, empty, long-text and error states where applicable. Record client, locale, resolution and UI scale. Check 1280 × 720 and 1920 × 1080 at normal and increased UI scale. Inspect icon readability at 20 units and selection without color.
3. Exercise keyboard dismissal, hover, drag, combat, reload, missing APIs, a competing addon and the module disabled. Check for invisible mouse targets, retained timers and altered native preferences. See the [optional in-game checks](VERIFY.md#optional-in-game-checks) for Forever and Retail.
4. Record any unmet design check before review. Resolve design exceptions with EKO in this standard and the shared widget implementation.
