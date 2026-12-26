# EkoSystem 0.54.0

A modular addon for **WoW Forever** and **WoW Retail**. [Download on CurseForge](https://www.curseforge.com/wow/addons/ekosystem)

- [**EkoBags**](docs/PLAYER_GUIDE.md#ekobags) combines bags, arranges bank and guild bank slots, and tracks gold across characters. Customize your bank separately and search the same grid from your bags in read-only mode.
- [**EkoMerchants**](docs/PLAYER_GUIDE.md#ekomerchants) repairs equipment, lets you search a merchant’s stock, [restocks reagents, food and ammunition](docs/PLAYER_GUIDE.md#restock-reagents-food-and-ammunition) with one click and helps you choose what to keep or sell.
- [**EkoTools**](docs/PLAYER_GUIDE.md#ekotools) can open a merchant, bank, trainer or flight map when it’s the only choice. It also estimates flight times and shows your progress and speed in flight, even after a UI reload. An optional sound and flashing warning tell you when your breath runs low underwater. On Forever, it can also replace your highest spell rank on your action bars and in click bindings when you learn a new one.
- [**EkoMaps**](docs/PLAYER_GUIDE.md#ekomaps) lets you move and resize the world map, preview unexplored terrain, see coordinates and find landmarks, travel routes and saved pins. An arrow leads you to a waypoint or to the [nearest flight master](docs/PLAYER_GUIDE.md#find-the-nearest-service), and on Forever also to the nearest innkeeper, repair, mailbox or trainer. On Forever, you can also see [zone levels and fishing skill](docs/PLAYER_GUIDE.md#world-map) and find [dungeon and raid entrances](docs/PLAYER_GUIDE.md#dungeon-and-raid-entrances), [services, trainers and vendors](docs/PLAYER_GUIDE.md#services-trainers-and-vendors) with locations from the Questie team, and [library books](docs/PLAYER_GUIDE.md#library-books). The icons you choose also appear [on the minimap](docs/PLAYER_GUIDE.md#icons-on-the-minimap). Start in `/eko` or type `/ekomap`.
- [**EkoSocial**](docs/PLAYER_GUIDE.md#ekosocial) has separate switches for buffs, resurrections, gifts and nearby level-ups. Choose one mode for all enabled responses. **Ask** previews a personalized reply. **Automatic** sends a built-in public emote without confirmation.
- [**EkoMinimaps**](docs/PLAYER_GUIDE.md#ekominimaps) can make the minimap square, zoom back out by itself, tuck addon buttons into Blizzard’s addon menu and hide the clock, calendar and tracking until you point at the map.

## Get started

1. Close WoW. Extract `EkoSystem-0.54.0.zip` into `_forever_/Interface/AddOns` or `_retail_/Interface/AddOns`.
2. Start WoW. In **AddOns**, enable **EkoSystem** and choose your modules.
3. Type `/eko` or click the silver **E** on the minimap to open settings.

**EkoMerchants → Repairs → Auto-repair equipment** starts on. Opening a shop that offers repairs spends your character’s money on Repair All, including when EkoTools opens the shop. The cost appears in your chat, visible only to you. Nothing else spends money without a click. The optional restock button shows its total first.

EkoBags, social responses, map and minimap changes, selling, restocking, green marks for known shop items, flight timers, the low breath warning, spell rank upgrades and **Auto-open NPC services** are off by default. EkoBags starts with **Sort on opening** enabled, which moves items. If you enable **Auto-sell junk**, eligible items sell without confirmation whenever a merchant opens, including through EkoTools.

Quick sell defaults to eight stacks per visit. **Sell all eligible stacks** starts off. Turning it on removes the limit. **Only the last 12 stacks can be bought back.**

[Player guide](docs/PLAYER_GUIDE.md) · [Upgrading](docs/PLAYER_GUIDE.md#upgrading) · [Diagnostics](docs/PLAYER_GUIDE.md#diagnostics) · [Contributing](CONTRIBUTING.md)
