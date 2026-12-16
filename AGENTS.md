# Working on EkoSystem

These instructions apply throughout this repository. EKO owns the design and reviews contributions.

## Before editing

1. Read [the design language](docs/DESIGN_LANGUAGE.md) and [contribution guide](CONTRIBUTING.md) first. Follow them for every module. Read [the architecture](docs/DESIGN.md) for boundaries, [verification](docs/VERIFY.md) for client and API changes, and [the README](README.md) for current player behavior. Resolve conflicting instructions in favor of the current user request and update affected documentation.
2. Check `git status --short --branch` and inspect the relevant code and tests. Preserve unrelated work. Ask EKO about unresolved product choices, especially defaults and actions that move or sell items.
3. Start each feature or fix on a short-lived branch from local `main`. Commit each independent change separately with a short, imperative message. Keep its regression tests and relevant documentation with it where practical. Do not combine unrelated changes.
4. Once the change is complete and the applicable checks pass, merge the branch into local `main` and leave `main` checked out. Push, open a pull request, publish or modify an installed client only when EKO requests it.

## Development contract

- Target Lua 5.1 on WoW Forever and Retail. Ship a single versioned ZIP with sibling addon folders. The parent EkoSystem loads EkoUI. Each playable module depends only on EkoSystem, registers through the core and works with its siblings absent. Keep planned features out of the archive.
- Preserve Blizzard’s fresh-install layout and bindings. Gameplay features are opt-in. Suggest conflicts and let the player choose. Apply changes idempotently and restore native frames and listeners on disable. Prefer events to polling.
- Use [shared widgets](EkoUI/Widgets.lua), the midnight and silver tokens and native localized font faces. Keep the left menu, General, searchable localized controls and disabled-module states consistent. Put every new phrase in every shipped locale with matching placeholders. Record asset sources and exports in [art](art/README.md).
- Declare relevant scopes per module. Preserve explicit Off, automatic inheritance, override breadcrumbs, reset and Undo. EkoBags and EkoMerchant use Account and Character only. Preserve existing profiles and permanent keep entries during migration.
- Keep the physical sort separate from visual ordering. Only submit sales on an explicit player click after revalidating merchant, inventory, exclusions and keep list. Never bypass protected actions or inspect restricted values. Stop the affected action when blocked.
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

For behavior changes, cover both clients, feature isolation and relevant failure paths. Report commands run and results. EKO handles in-game testing separately. Use automated checks for releases and do not request manual test results as part of publishing. Keep archives, account files, client snapshots and credentials out of Git. No release license has been selected.
