# Contributing to EkoSystem

EKO reviews changes. Public development and licensing are pending. Keep a proposed change small enough to test on its own. Use a short-lived branch and one pull request per feature or fix. Include the affected module, exact client and build, language, steps to reproduce, expected result, observed result and tests run. Remove personal data from logs and screenshots.

Every UI change must follow the [design language](docs/DESIGN_LANGUAGE.md). Reuse EkoUI widgets and include the relevant visual states from its review checklist. Add new artwork to the [icon catalog](art/README.md).

## Local checks

With Lua 5.1 and Python 3.10+ on your path, run the following from the repository root. On Windows, use `py` in place of `python3` if needed.

```sh
lua5.1 tests/run.lua
python3 tools/package.py
python3 tests/test_distribution.py
python3 tests/test_curseforge.py
python3 tools/check_api.py
```

The first four checks are offline. The release tests use Git in a temporary directory. The last check downloads two public source archives into memory. See [verification](docs/VERIFY.md) for offline snapshots and the response to a change. The package builder checks all manifests, design rules, icons, translation keys and format arguments, then writes a single `dist/EkoSystem-<version>.zip` for both clients. Use `--check` to skip writing files. Set `EKOSYSTEM_ADDONS_DIR` to the extraction directory containing EkoSystem, EkoBags and EkoMerchant to test the release files with the Lua harness.

On Windows, run `py tools/check_client.py` for a read-only comparison with the installed Forever client. After a test install, use `--require-current` and compare the loaded versions in `/eko status`. See [local client checks](docs/VERIFY.md#check-an-installed-client).

## Small contributions

- **Translation** — Edit the relevant module’s Locales file. Preserve the format tokens in their original order. Check narrow buttons and the longest messages in game. English loads first and other tables return immediately unless selected. Keep names and IDs stable between languages.
- **Bug fix** — Add a failing case in tests/run.lua, extend tests/client.lua only where needed, fix the behavior and run both client mocks. Record any untested client explicitly.
- **Feature** — Start in the owning module. Declare a key, label and default. Keep activation reversible. Register with EkoUI, implement Apply and Disable, and tear down frames, timers and listeners on disable. Treat repeated application as normal. Keep feature code out of the core. Register optional events with EkoSystem.Listen. Update the API watch list for new dependencies.
- **New module** — Add the module to MODULES in tools/package.py when playable. Give it its own matching folder and TOC, with Group and Dependencies both set to EkoSystem. Match the core version and interfaces, list the localized notes and provide a module icon. Use the private table shared by that TOC, as in EkoBags/Init.lua. Register it with EkoSystem.Register and use EkoSystem.Widgets. Add a row in the design language. Test loading the actual ZIP with this module present and absent. Use a stable module name for saved options. Verify it works with other features off. Declare supported scopes, index localized choices and help text, and provide an unloaded sidebar glyph. Use section and symbol on each group’s first option. Extend navigation before exceeding three groups, eight option rows or nine module entries.
- **Data correction** — Include the ID, client, build, locale, observation or permitted source and a reproducible check. Avoid copying code, artwork, translations or datasets from other addons without verified rights.

Do not commit game installations, account files, credentials, generated archives or API source snapshots. Keep the same version in every shipped TOC. EKO handles [optional in-game checks](docs/VERIFY.md#optional-in-game-checks) separately from publishing.

## Publish to CurseForge

Maintain the player-facing project description in [CURSEFORGE.md](CURSEFORGE.md). Update it when shipped features or defaults change. The release workflow uploads the archive and changelog only. Project page edits are separate.

The [verification workflow](.github/workflows/verify.yml) submits one tested ZIP when a push to `main` increases the addon version. Merging a pull request counts as a push. EKO reviews the release before merging the version change. No Git tag or GitHub Release is needed.

### One-time setup

1. Choose the release license and [create the World of Warcraft addon project](https://authors.curseforge.com/#/projects/create/choose-game). Copy the numeric project ID. Use one listing for the whole suite.
2. Generate an [author API token](https://authors.curseforge.com/#/settings/api-tokens) from an account with upload permission. The workflow sends the token in the `X-Api-Token` header to identify the account. The project ID in the upload URL selects the listing. Double-check the ID if you manage several projects. Keep the token out of commits, issues and logs.
3. In the GitHub repository, open **Settings → Environments → New environment** and name it `curseforge`. Under **Deployment branches and tags**, select **Selected branches and tags** and allow the branch `main` only. Leave required reviewers off for automatic uploads after merge. Protect `main` and review workflow changes. See [GitHub environment settings](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments) for plan availability.
4. In `curseforge`, choose **Environment secrets → Add secret**. Name it `CURSEFORGE_API_TOKEN`, paste the token into the value field and save it. GitHub stores [environment secrets](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets#creating-secrets-for-an-environment) separately from the public files. The workflow contains only the secret name.
5. Under **Environment variables → Add variable**, set `CURSEFORGE_PROJECT_ID` to the numeric project ID. Enable GitHub Actions for the repository. Use this workflow as the only uploader for the project.

Only the upload step reads the token. Review changes to any workflow that can run on `main` and use the `curseforge` environment, since those jobs can request its secrets.

### Publish a version

1. Update `## Version` together in [EkoSystem](EkoSystem.toc), [EkoBags](EkoBags/EkoBags.toc) and [EkoMerchant](EkoMerchant/EkoMerchant.toc). Use a version such as `0.1.0`. **Every upload uses the CurseForge Release channel**, even if the version contains an `-alpha.N` or `-beta.N` suffix. The game version names come from the reviewed interface numbers in the parent TOC.
2. Review the **public changelog**. It includes non-merge commit titles since the previous version change on main, including earlier pushes. Only the parent TOC and Lua, TGA and TOC files under shipped modules count. On a committed release branch with current Git history, run `py tools/curseforge.py origin/main` to preview `dist/curseforge.json` offline. An unchanged version produces no output. A squash merge replaces the branch commit titles with the squash commit title.
3. Push or merge the version change to `main`. Under **Actions → Check EkoSystem**, the `publish` job waits for both `addon` and `api` to pass. It submits the exact ZIP tested by Lua using the [CurseForge Upload API](https://support.curseforge.com/support/solutions/articles/9000197321). The run summary reports the file ID. CurseForge publishes after approval.

Only the final version in a push is submitted. Branch creation, deletion, force pushes, pull request checks, schedules and manual dispatches never publish. A lower or unsupported version fails the release check. Fix transient errors or missing settings and rerun the failed jobs on the original push. A rerun skips an upload already recorded as successful for that run. If a submission timed out, check the CurseForge Files tab before retrying. For a code fix after a failed push, use a fresh version.
