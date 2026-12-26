# Contributing to EkoSystem

EKO reviews changes. Public development and licensing are pending. Keep a proposed change small enough to test on its own. Include the affected module, exact client and build, language, steps to reproduce, expected result, observed result and tests run. Remove personal data from logs and screenshots.

Every UI change must follow the [design language](docs/DESIGN_LANGUAGE.md). Reuse EkoUI widgets and include the relevant visual states from its review checklist. Add new artwork to the [icon catalog](art/README.md).

## One local version per change

Choose the version from the highest-impact change since the preceding release. A fix to existing behavior increments the patch. A new feature or module increments the minor version and resets the patch to zero, even when the feature starts off. For example, adding EkoTools flight paths takes `0.1.25` to `0.2.0`. A subsequent fix would take it to `0.2.1`. A breaking change to a stable interface increments the major version and resets both lower numbers to zero.

1. The **coordinator** creates a separate branch and Git worktree from local `main` for every independent change. Use the ignored `/.worktrees/` directory at the repository root, for example `git worktree add -b fix/bag-order .worktrees/bag-order main`. If the host creates worktrees elsewhere, link each assigned checkout under `.worktrees/` and verify that Git ignores the link. Assign one subagent per change and allocate versions in merge order.
2. The **assigned subagent** implements only that change in the assigned worktree, including relevant tests and documentation. Set `## Version` in [EkoSystem](EkoSystem.toc), [EkoBags](EkoBags/EkoBags.toc), [EkoMerchants](EkoMerchants/EkoMerchants.toc), [EkoTools](EkoTools/EkoTools.toc), [EkoMaps](EkoMaps/EkoMaps.toc), [EkoSocial](EkoSocial/EkoSocial.toc) and [EkoMinimaps](EkoMinimaps/EkoMinimaps.toc) together. Update the version and ZIP name in the [README](README.md). Run the [local checks](#local-checks), commit with a short imperative title and report the branch, worktree path, commit and results. Leave integration to the coordinator. Do not create another worktree or delegate again.
3. The **coordinator** reviews and merges branches into local `main` one at a time in version order. Each branch must include the current local `main`. Check the size of the version increase against the actual changes. If the base or version changed, update the branch in its worktree and rerun the applicable checks. Merge only after they pass on the final commit. Leave `main` checked out in the primary checkout.
4. After each successful local merge, the **coordinator** preserves the tested `EkoSystem-<version>.zip` in the primary checkout’s `dist/`. Verify the copy without overwriting a different file. Match the branch, tip and real path in `git worktree list --porcelain`. Confirm the exact tip is merged with `git merge-base --is-ancestor <tip> main`. Check the worktree with `git -C <path> status --short --untracked-files=all --ignored`. Stop cleanup on any failed check, pending edits or unrelated files.
5. From the primary checkout, the **coordinator** checks for this change’s `.worktrees/` link or junction. If present, verify it points to the registered path and unlink only that entry. Run `git worktree remove <path>` on the registered path, then `git branch -d <branch>` on the merged local branch. Verify the link, worktree, registration and local branch are gone. Never force removal or prune other worktrees.

Local integration ends here. Push, open or merge a pull request, publish or modify an installed client only with EKO’s explicit authorization for that action.

## Local checks

With Lua 5.1 and Python 3.10+ on your path, run the following from the repository root. On Windows, use `py` in place of `python3` if needed.

```sh
lua5.1 tests/run.lua
python3 tools/package.py
python3 tests/test_distribution.py
python3 tests/test_curseforge.py
python3 tests/test_timings.py
python3 tools/check_api.py
```

The first five checks are offline. The release tests use Git in a temporary directory. The last check downloads two public source archives into memory. See [verification](docs/VERIFY.md) for offline snapshots and the response to a change. The package builder checks all manifests, design rules, icons, translation keys and format arguments, then writes a single `dist/EkoSystem-<version>.zip` for both clients. Use `--check` to skip writing files. Set `EKOSYSTEM_ADDONS_DIR` to the extraction directory containing EkoSystem, EkoBags, EkoMerchants, EkoTools, EkoMaps, EkoSocial and EkoMinimaps to test the release files with the Lua harness.

On Windows, run `py tools/check_client.py` for a read-only comparison with the installed Forever client. After a test install, use `--require-current` and compare the loaded versions in `/eko status`. See [local client checks](docs/VERIFY.md#check-an-installed-client).

## Small contributions

- **Translation** — Edit the relevant module’s Locales file. Preserve the format tokens in their original order. Check narrow buttons and the longest messages in game. English loads first and other tables return immediately unless selected. Keep names and IDs stable between languages.
- **Bug fix** — Add a failing case beside the behavior it covers in [core](tests/core), [bags](tests/bags), [merchant](tests/merchant), [tools](tests/tools), [maps](tests/maps), [social](tests/social), [minimaps](tests/minimaps) or [integration](tests/integration). Register new scenarios in [the runner](tests/run.lua). Extend the relevant [client mock](tests/client) only where needed. Fix the behavior and [run the Lua suite](docs/VERIFY.md#lua-tests) on both clients. Record any untested client explicitly.
- **Feature** — Start in the owning module. Declare a key, label and default. Keep activation reversible. Register with EkoUI, implement Apply and Disable, and tear down frames, timers and listeners on disable. Treat repeated application as normal. Keep feature code out of the core. Register optional events with EkoSystem.Listen. Update the API watch list for new dependencies.
- **New module** — Add the module to MODULES in tools/package.py when playable. Give it its own matching folder and TOC, with Group and Dependencies both set to EkoSystem. Match the core version and interfaces, list the localized notes and provide a module icon. Use the private table shared by that TOC, as in EkoBags/Init.lua. Register it with EkoSystem.Register and use EkoSystem.Widgets. Add a row in the design language. Test loading the actual ZIP with this module present and absent. Use a stable module name for saved options. Verify it works with other features off. Declare supported scopes, index localized choices and help text, and provide an unloaded sidebar glyph. Use section and symbol on each group’s first option. Aim for at most three sections and nine option rows on a page. A longer page [scrolls](docs/DESIGN_LANGUAGE.md#scrolling-pages). Keep it under two screens and add tabs only for separate windows or topics. Extend navigation before exceeding four group tabs or twelve module entries.
- **Data correction** — Include the ID, client, build, locale, observation or permitted source and a reproducible check. Avoid copying code, artwork, translations or datasets from other addons without verified rights.

Do not commit game installations, account files, credentials, generated archives or API source snapshots. Keep the same version in every shipped TOC. EKO handles [optional in-game checks](docs/VERIFY.md#optional-in-game-checks) separately from publishing.

## Publish to CurseForge

Maintain the player-facing project description in [CURSEFORGE.md](CURSEFORGE.md). Update it when shipped features or defaults change. The release workflow uploads the archive and changelog only. Project page edits are separate.

The [verification workflow](.github/workflows/verify.yml) submits one tested ZIP when a push to GitHub’s `main` increases the addon version. Merging a pull request on GitHub counts as a push. EKO reviews the release before publication. No Git tag or GitHub Release is needed.

### One-time setup

1. Choose the release license and [create the World of Warcraft addon project](https://authors.curseforge.com/#/projects/create/choose-game). Copy the numeric project ID. Use one listing for the whole suite.
2. Generate an [author API token](https://authors.curseforge.com/#/settings/api-tokens) from an account with upload permission. The workflow sends the token in the `X-Api-Token` header to identify the account. The project ID in the upload URL selects the listing. Double-check the ID if you manage several projects. Keep the token out of commits, issues and logs.
3. In the GitHub repository, open **Settings → Environments → New environment** and name it `curseforge`. Under **Deployment branches and tags**, select **Selected branches and tags** and allow the branch `main` only. Leave required reviewers off for automatic uploads after merge. Protect `main` and review workflow changes. See [GitHub environment settings](https://docs.github.com/en/actions/how-tos/deploy/configure-and-manage-deployments/manage-environments) for plan availability.
4. In `curseforge`, choose **Environment secrets → Add secret**. Name it `CURSEFORGE_API_TOKEN`, paste the token into the value field and save it. GitHub stores [environment secrets](https://docs.github.com/en/actions/how-tos/write-workflows/choose-what-workflows-do/use-secrets#creating-secrets-for-an-environment) separately from the public files. The workflow contains only the secret name.
5. Under **Environment variables → Add variable**, set `CURSEFORGE_PROJECT_ID` to the numeric project ID. Enable GitHub Actions for the repository. Use this workflow as the only uploader for the project.

Only the upload step reads the token. Review changes to any workflow that can run on `main` and use the `curseforge` environment, since those jobs can request its secrets.

### Publish a version

1. Confirm the tested version on local `main` matches all shipped TOCs and the README. **Every upload uses the CurseForge Release channel**, even if the version contains an `-alpha.N` or `-beta.N` suffix. The game version names come from the reviewed interface numbers in the parent TOC.
2. Review the **public changelog**. It lists every version on `main` from newest to oldest, including intermediate versions in the same push and the original `0.1.0-alpha.1` from `EkoUI/EkoUI.toc`. Run `py tools/curseforge.py origin/main` on local `main` with full Git history to preview `dist/curseforge.json` offline. An unchanged version produces no output.
3. Only when EKO authorizes publication, push to GitHub’s `main` or merge the authorized pull request there. Under **Actions → Check EkoSystem**, the `publish` job waits for both `addon` and `api` to pass. It submits the exact ZIP tested by Lua using the [CurseForge Upload API](https://support.curseforge.com/support/solutions/articles/9000197321). The run summary reports the file ID. CurseForge publishes after approval.

Each section includes changes since the preceding version bump, even from earlier pushes. The newest section extends through the end of the push. Each non-merge commit that touches the parent TOC, a shipped `Bindings.xml` file or a Lua, TGA or TOC file under a shipped module contributes its title once. The merchant module’s folder from before 0.44.0 still counts under its old name. A squash merge replaces the branch commit titles with the squash commit title. A shallow checkout cannot build the changelog.

Only the final version in a push is submitted. Branch creation, deletion, force pushes, pull request checks, schedules and manual dispatches never publish. A lower or unsupported version fails the release check. Fix transient errors or missing settings and rerun the failed jobs on the original push. A rerun skips an upload already recorded as successful for that run. If a submission timed out, check the CurseForge Files tab before retrying. For a code fix after a failed push, use a fresh version.
