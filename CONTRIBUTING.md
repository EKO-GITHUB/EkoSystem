# Contributing to EkoSystem

EKO reviews changes. Public development and licensing are pending. Keep a proposed change small enough to test on its own. Use a short-lived branch and one pull request per feature or fix. Include the affected module, exact client and build, language, steps to reproduce, expected result, observed result and tests run. Remove personal data from logs and screenshots.

## Local checks

With Lua 5.1 and Python 3.10+ on your path, run the following from the repository root. On Windows, use `py` in place of `python3` if needed.

```sh
lua5.1 tests/run.lua
python3 tools/package.py
python3 tools/check_api.py
```

The first two checks are offline. The last downloads two public source archives into memory. See [verification](docs/VERIFY.md) for offline snapshots and the response to a change. The package builder checks EkoSystem.toc, translation keys and format arguments, then writes a single `dist/EkoSystem-<version>.zip` for both clients. Use `--check` to skip writing files. Set `EKOSYSTEM_ADDON_DIR` to the extracted EkoSystem folder to test the release files with the Lua harness.

## Small contributions

- **Translation** — Edit the relevant module’s Locales file. Preserve the format tokens in their original order. Check narrow buttons and the longest messages in game. English loads first and other tables return immediately unless selected. Keep names and IDs stable between languages.
- **Bug fix** — Add a failing case in tests/run.lua, extend tests/client.lua only where needed, fix the behavior and run both client mocks. Record any untested client explicitly.
- **Feature** — Start in the owning module. Declare a key, label and default. Keep activation reversible. Register with EkoUI, implement Apply and Disable, and tear down frames, timers and listeners on disable. Treat repeated application as normal. Keep feature code out of the core. Register optional events with EkoUI.Listen. Update the API watch list for new dependencies.
- **New module** — Add the new files to EkoSystem.toc after the core and add the module to MODULES in tools/package.py. Every file receives the same addon name and private table. Keep each module’s state and translations in its own subtable, as in EkoBags/Init.lua. Use a stable module name for saved options. Verify it works with other features off. Before exceeding four rows of options or eight active feature tabs, extend the settings layout to scroll.
- **Data correction** — Include the ID, client, build, locale, observation or permitted source and a reproducible check. Avoid copying code, artwork, translations or datasets from other addons without verified rights.

Do not commit game installations, account files, credentials, generated archives or API source snapshots. Set the release version in EkoSystem.toc. A release requires passing offline checks and recorded in-game smoke tests for both targets. No automatic publishing is configured.
