# EkoSystem

<img src="art/EkoSystem.png" width="64" alt="Silver E and star"> <img src="art/EkoBags.png" width="64" alt="EkoBags"> <img src="art/Merchant.png" width="64" alt="Merchant review">

EKO’s modular interface for **WoW Forever** and **WoW Retail**. One EkoSystem download works for both clients. Local alpha 0.1.0-alpha.3 includes the EkoUI core and EkoBags. In-game verification is outstanding.

## Install the local alpha

1. Close WoW. Back up the current Interface and WTF folders before testing.
2. Extract `EkoSystem-0.1.0-alpha.3.zip` into `_forever_/Interface/AddOns` or `_retail_/Interface/AddOns`. Keep both top-level folders side by side. The ZIP installs `EkoSystem/EkoSystem.toc` and `EkoBags/EkoBags.toc`. To play on both clients, extract the same ZIP into each.
3. Enable **EkoSystem** in WoW’s AddOns panel. Expand its group and enable **EkoBags** for inventory features. Reload if prompted. Click the **silver E** on the minimap or open **/eko** or Settings → AddOns → EkoSystem. Drag the icon around the rim or toggle **Minimap icon** at the bottom of **/eko**. Position and visibility are account-wide per client. A fresh profile leaves bags and selling untouched.
4. Choose the scope on the left. Set **One bag + search** to On to use Blizzard’s combined inventory, search field and slot controls with the EKO toolbar. The game will physically sort eligible items once on normal opening. Switch **Sort on opening** off first if you prefer manual sorting. Use **Sort** on the toolbar at any time the inventory is safe to sort. The addon skips unsafe automatic sorts.
5. Turn on **Review gray items** independently. Use **/ekobags** or **Review junk** at a merchant. Review each page of up to eight stacks. **Keep** protects every copy of that item ID across the account in this client. Remove exceptions under **Keep list**. EkoBags never deletes items. A sale requires a click, an active merchant and unchanged slots. Confirm actual sales in game and refresh before selling another page.

**Important** — Blizzard’s sell-all button and other addons have their own rules. They cannot see EkoBags’ keep list. Disable any other automatic seller before testing. With Bagnon or another inventory replacement you can use merchant review alone. Overlap warnings are suggestions. EkoSystem never disables another addon.

### Upgrading from alpha.2

Close WoW and back up your installation. Move the old EkoSystem folder out of AddOns to avoid leaving behind its nested EkoBags. Extract the single new ZIP as described above. Restart the client so it discovers the new top-level folder. Leave WTF untouched. EkoSystem still owns both saved tables, including the keep list. Check the list before selling. To roll back, close the game, move both new folders out of AddOns and restore the old folder and matching settings backup.

### Upgrading from alpha.1

With WoW closed, move the old top-level `EkoUI` and `EkoBags` folders out of AddOns before installing. Extract both new top-level folders together. WoW now stores both settings tables in one file. Old profiles and keep lists do not migrate automatically. If you tested alpha.1, restore your preferences and check your keep list before selling.

## Profiles

Choose an editing scope to change individual values. Read the source beside each active value. **Inherit** removes only the selected override. The last applicable setting wins, in this order.

1. Account, shared by characters in the same client
2. Role
3. Class
4. Specialization
5. Character
6. Active Forever talent group or Retail saved loadout
7. Exact talent build, if an export is available

To set up a dual-spec Priest, select the first group, cycle **Preview** to Healer and choose **Apply**. Repeat with Damage in the second group. Set the desired options in each role or slot. Changing talent points preserves slot settings. Only an explicit exact-build override follows the talent export. Unavailable scopes are disabled. The role applies to the selected module, using the character when no slot or loadout is identifiable. **Undo** reverts the most recent settings edit or role assignment in the current session. It cannot reverse a sale or a physical sort.

Role previews show resolved options and an accent color. No role turns on gameplay features or changes keybindings by itself. A more specific override can hide a role change. English, German, French, Italian, Spanish for Spain and Latin America, Brazilian Portuguese, Russian, Korean, Simplified Chinese and Traditional Chinese load automatically. British English uses the English fallback. A European Portuguese table is included as well. Translation and layout review by native speakers is welcome.

## Status and scope

**/eko status** prints the loaded addon versions, client, build, interface and enabled features. If Blizzard blocks a sale or sort, stop using that action and capture the message. EkoBags stops requesting the affected action for the session. To unload EkoBags completely, uncheck **EkoBags** in AddOns and reload. The EkoSystem launcher and settings remain available. For finer control, change **One bag + search** and **Review gray items** independently in **/eko**. EkoFrames, EkoPlates, EkoBars, EkoAuras, EkoCooldowns, EkoChat and EkoTools are planned modules and are excluded from the alpha.

- [CurseForge findings and catalog](docs/research/README.md)
- [Design language for every module](docs/DESIGN_LANGUAGE.md) and [original icons](art/README.md)
- [Design, client references and roadmap](docs/DESIGN.md)
- [API verification, compatibility checks and in-game test plan](docs/VERIFY.md)
- [Contributing and building](CONTRIBUTING.md)

No public release or update channel is live. Updates will be managed outside WoW with CurseForge or GitHub releases through an addon manager. No license has been selected yet.
