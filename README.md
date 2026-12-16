# EkoSystem

EKO’s modular interface for **WoW Forever** and **WoW Retail**. Local alpha 0.1.0-alpha.1. The first playable slice includes EkoUI and EkoBags. In-game verification is outstanding.

## Install the local alpha

1. Close WoW. Back up the current Interface and WTF folders before testing.
2. Extract the EkoSystem archive under `_forever_/Interface/AddOns` or `_retail_/Interface/AddOns`. Check for `AddOns/EkoUI/EkoUI.toc` and `AddOns/EkoBags/EkoBags.toc`. The two individual archives give the same result. Use one installation method per client.
3. Enable the two addons in WoW. Open **/eko** or Settings → AddOns → EkoSystem. A fresh profile leaves bags and selling untouched. EkoUI can run alone.
4. Choose the scope on the left. Set **One bag + search** to On to use Blizzard’s combined inventory, search field and slot controls with the EKO toolbar. The game will physically sort eligible items once on normal opening. Switch **Sort on opening** off first if you prefer manual sorting. Use **Sort** on the toolbar at any time the inventory is safe to sort. The addon skips unsafe automatic sorts.
5. Turn on **Review gray items** independently. Use **/ekobags** or **Review junk** at a merchant. Review each page of up to eight stacks. **Keep** protects every copy of that item ID across the account in this client. Remove exceptions under **Keep list**. EkoBags never deletes items. A sale requires a click, an active merchant and unchanged slots. Confirm actual sales in game and refresh before selling another page.

**Important** — Blizzard’s sell-all button and other addons have their own rules. They cannot see EkoBags’ keep list. Disable any other automatic seller before testing. With Bagnon or another inventory replacement you can use merchant review alone. Overlap warnings are suggestions. EkoSystem never disables another addon.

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

**/eko status** prints the client, build, interface and enabled features. If Blizzard blocks a sale or sort, stop using that action and capture the message. EkoBags stops requesting the affected action for the session. Use **/eko** to switch off individual features or disable the affected addon at character selection. Leave DBM, Details and your other specialist addons in place. EkoFrames, EkoPlates, EkoBars, EkoAuras, EkoCooldowns, EkoChat and EkoTools are disabled manifests with no gameplay code and are excluded from the alpha zips.

- [CurseForge findings and catalog](docs/research/README.md)
- [Design, client references and roadmap](docs/DESIGN.md)
- [API verification, compatibility checks and in-game test plan](docs/VERIFY.md)
- [Contributing and building](CONTRIBUTING.md)

No public release or update channel is live. Updates will be managed outside WoW with CurseForge or GitHub releases through an addon manager. No license has been selected yet.
