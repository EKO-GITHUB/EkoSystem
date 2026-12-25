# Working on EkoSystem

These instructions apply throughout this repository. EKO owns the design and reviews contributions.

## Before editing

1. Read [the design language](docs/DESIGN_LANGUAGE.md) and [contribution guide](CONTRIBUTING.md) first. Follow them for every module. Read [the architecture](docs/DESIGN.md) for boundaries, [verification](docs/VERIFY.md) for client and API changes, and [the README](README.md) for current player behavior. Resolve conflicting instructions in favor of the current user request and update affected documentation.
2. Check `git status --short --branch` and inspect the relevant code and tests. Preserve unrelated work. Ask EKO about unresolved product choices, especially defaults and actions that move or sell items.

## One local version per change

1. **Coordinator** — For every independent change, create a short-lived branch from local `main` and a dedicated Git worktree under the ignored `/.worktrees/` directory. If the host creates worktrees elsewhere, link each assigned checkout under `.worktrees/` and verify that Git ignores the link. Assign one subagent per change and [choose the version](CONTRIBUTING.md#one-local-version-per-change) in merge order. Use a patch for fixes, a minor bump with patch reset to zero for new features or modules, and a major bump for breaking changes to a stable interface.
2. **Assigned subagent** — Work only in the assigned checkout. Do not delegate again, create another worktree or merge into `main`. Include relevant tests and documentation, set the assigned version in every shipped TOC and update the README version and ZIP name. Run the applicable checks, commit with a short imperative title and report the branch, worktree path, commit and results to the coordinator.
3. **Coordinator** — Review one branch at a time in version order. Ensure it includes the latest local `main` and that the version increase matches the change. If the base or version changed, update the branch in its worktree and rerun checks. Merge into local `main` only after the applicable checks pass on the final commit. Leave `main` checked out in the primary checkout.
4. **Coordinator** — After each successful local merge, preserve the tested versioned ZIP in the primary checkout’s `dist/`. Verify that local `main` contains the exact branch tip and the registered worktree is clean. Check untracked and ignored files for unrelated work. Stop cleanup if any check fails or unrelated work is present.
5. **Coordinator** — If this change has a `.worktrees/` link or junction, verify it points to the registered worktree and unlink only that entry. From the primary checkout, run `git worktree remove <registered-path>` followed by `git branch -d <branch>` for the merged local branch. Verify the link, worktree, registration and local branch are gone. Never force removal or prune other worktrees.

Push, open or merge a pull request, publish or modify an installed client only when EKO explicitly authorizes that action. A version increase pushed to `main` triggers the [release workflow](CONTRIBUTING.md#publish-to-curseforge).

## Development contract

- Target Lua 5.1 on WoW Forever and Retail. Ship a single versioned ZIP with sibling addon folders. The parent EkoSystem loads EkoUI. Each playable module depends only on EkoSystem, registers through the core and works with its siblings absent. Keep planned features out of the archive.
- Preserve Blizzard’s fresh-install layout and bindings. Gameplay features are opt-in. Suggest conflicts and let the player choose. Apply changes idempotently and restore native frames and listeners on disable. Prefer events to polling.
- Use [shared widgets](EkoUI/Widgets.lua), the midnight and silver tokens and native localized font faces. Keep the left menu, General, searchable localized controls and disabled-module states consistent. Put every new phrase in every shipped locale with matching placeholders. Record asset sources and exports in [art](art/README.md).
- Declare relevant scopes per module. Preserve explicit Off, automatic inheritance, override breadcrumbs, reset and Undo. EkoBags and EkoMerchants use Account and Character only. Preserve existing profiles and permanent keep entries during migration.
- Keep quest features, quest data and quest icons, such as available quests, objectives and turn-ins, out of EkoMaps and every other module. They belong in the planned EkoQuests module.
- QuestieDB IDs and locations may be copied with credit to Questie. EKO approved this source despite its license note, as an exception to the [data rule](CONTRIBUTING.md). Take only non-quest layers, such as services and crafting stations. Icons, code and text stay original. The approval covers no other addon, so ask EKO first.
- Keep the physical sort separate from visual ordering. Quick sell defaults to Off. When enabled, automatically offer one eligible batch per merchant opening without confirmation. Require an explicit click for reviewed pages and any additional quick sale. Revalidate merchant, inventory, exclusions and keep list before each request. Never bypass protected actions or inspect restricted values. Stop the affected action when blocked.
- Check both client implementations and generated API declarations when changing game interactions. Update the API watch list. Review any baseline difference before accepting it. Interface numbers and a successful Lua call alone cannot establish compatibility.

## Verification

Run the applicable checks from the repository root with Python 3.10+ and Lua 5.1. On Windows use `py` for `python3`.

```sh
lua5.1 tests/run.lua
python3 tools/package.py
python3 tests/test_distribution.py
python3 tests/test_curseforge.py
python3 tools/check_api.py
```

The API comparison downloads the public UI mirrors. Use `--snapshots PATH` for reviewed offline archives. On Windows, `py tools/check_client.py` compares the installed Forever build and files read-only. Point `EKOSYSTEM_ADDONS_DIR` at the directory containing the extracted addon folders to repeat the Lua tests against the ZIP.

On EKO’s PC, faster runners of the same checks lie in the ignored `.build/` of the primary checkout. Run them in Git Bash. If they are gone, use the commands above.

- `bash /c/workspaces/EkoSystem/.build/breath-dungeons/suite.sh <checkout>` runs the Lua suite in 16 parallel shards. All 16 must pass.
- `bash /c/workspaces/EkoSystem/.build/merchants-046/checks.sh <checkout> <version>` builds the ZIP, then runs every release check in parallel, the suite on the extracted ZIP included.
- `py .build/merchants-046/find.py REGEX NAME_REGEX [CONTEXT]` searches both client source archives. `py .build/merchants-046/show.py forever@/File.lua@1@50` prints lines of one file.
- Lua 5.1 is `.build/bag-check/lua5.1.exe`. The reviewed API archives for `--snapshots` are in `.build/bag-check`.

For behavior changes, cover both clients, feature isolation and relevant failure paths. Report commands run and results. EKO handles in-game testing separately. Use automated checks for releases and do not request manual test results as part of publishing. Keep archives, account files, client snapshots and credentials out of Git. No release license has been selected.
