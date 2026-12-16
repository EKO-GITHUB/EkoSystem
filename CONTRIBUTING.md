# Contributing to EkoSystem

EKO reviews changes. Public development and licensing are pending. Keep a proposed change small enough to test on its own. Use a short-lived branch and one pull request per feature or fix. Include the affected module, exact client and build, language, steps to reproduce, expected result, observed result and tests run. Remove personal data from logs and screenshots.

Every UI change must follow the [design language](docs/DESIGN_LANGUAGE.md). Reuse EkoUI widgets and include the relevant visual states from its review checklist. Add new artwork to the [icon catalog](art/README.md).

## Local checks

With Lua 5.1 and Python 3.10+ on your path, run the following from the repository root. On Windows, use `py` in place of `python3` if needed.

```sh
lua5.1 tests/run.lua
python3 tools/package.py
python3 tests/test_distribution.py
python3 tools/check_api.py
```

The first three checks are offline. The last downloads two public source archives into memory. See [verification](docs/VERIFY.md) for offline snapshots and the response to a change. The package builder checks all manifests, design rules, icons, translation keys and format arguments, then writes a single `dist/EkoSystem-<version>.zip` for both clients. Use `--check` to skip writing files. Set `EKOSYSTEM_ADDONS_DIR` to the extraction directory containing EkoSystem, EkoBags and EkoMerchant to test the release files with the Lua harness.

On Windows, run `py tools/check_client.py` for a read-only comparison with the installed Forever client. After a test install, use `--require-current` and compare the loaded versions in `/eko status`. See [local client checks](docs/VERIFY.md#check-an-installed-client).

## Small contributions

- **Translation** — Edit the relevant module’s Locales file. Preserve the format tokens in their original order. Check narrow buttons and the longest messages in game. English loads first and other tables return immediately unless selected. Keep names and IDs stable between languages.
- **Bug fix** — Add a failing case in tests/run.lua, extend tests/client.lua only where needed, fix the behavior and run both client mocks. Record any untested client explicitly.
- **Feature** — Start in the owning module. Declare a key, label and default. Keep activation reversible. Register with EkoUI, implement Apply and Disable, and tear down frames, timers and listeners on disable. Treat repeated application as normal. Keep feature code out of the core. Register optional events with EkoSystem.Listen. Update the API watch list for new dependencies.
- **New module** — Add the module to MODULES in tools/package.py when playable. Give it its own matching folder and TOC, with Group and Dependencies both set to EkoSystem. Match the core version and interfaces, list the localized notes and provide a module icon. Use the private table shared by that TOC, as in EkoBags/Init.lua. Register it with EkoSystem.Register and use EkoSystem.Widgets. Add a row in the design language. Test loading the actual ZIP with this module present and absent. Use a stable module name for saved options. Verify it works with other features off. Declare supported scopes, index localized choices and help text, and provide an unloaded sidebar glyph. Use section and symbol on each group’s first option. Extend navigation before exceeding three groups, eight option rows or nine module entries.
- **Data correction** — Include the ID, client, build, locale, observation or permitted source and a reproducible check. Avoid copying code, artwork, translations or datasets from other addons without verified rights.

Do not commit game installations, account files, credentials, generated archives or API source snapshots. Set the same release version in every shipped TOC. A release requires passing offline checks and recorded in-game smoke tests for both targets. No automatic publishing is configured.
