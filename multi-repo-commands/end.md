Commit and push the changes, then switch back to the default branch.

Use the repo paths and default branches from the table in `/start`.

## Commit message pattern
- `frontend` + `mobile`: `Project <name> - <short description>` + `Co-Authored-By`
- `data`: a description based on the changed files + `Co-Authored-By`

## Step 1 — Find the project name
Run in parallel for all repos: `git -C <repo> branch --show-current`

Rules:
- Repos on `main`/`master` are not part of this run.
- Repos on a feature branch are active; remove `feature/` to get the name.
- All active repos must be on the **same** branch — if not, stop and tell the
  user.
- If no repo is on a feature branch — stop and tell the user.

## Step 2 — Review the changes
For active repos only, in parallel:
- **frontend:** `git -C <frontend> checkout <default-branch> -- tsconfig.json && git -C <frontend> status && git -C <frontend> diff HEAD`
  > `tsconfig.json` was changed by `/start` for the editor only. It is reset
  > here so it is never committed.
- **mobile / data:** `git -C <repo> status && git -C <repo> diff HEAD`

Use the tracked changes and new files to write the commit messages. Skip
repos with no changes.

**Changelog check (frontend):** if changed files are outside the project
folders and `CHANGELOG.md` was not changed, ask the user:
> Shared code was changed — add a CHANGELOG.md entry? (Yes / No)

If yes, add an entry for today in the format described at the top of
`CHANGELOG.md`.

## Step 3 — Commit and push
One repo after another (frontend → mobile → data), only repos with changes:
- `git -C <repo> add -A`, commit with the message, push.
- **frontend:** after `add -A`, run `git -C <frontend> restore --staged tsconfig.json`.

## Step 4 — Switch back
For active repos: `git -C <repo> checkout <default-branch> && git -C <repo> pull`

## Step 5 — Summary
Print:

    Project ended: <name>

    Repos:    frontend ✓   mobile —   data ✓

    Commits:
      frontend  Project <name> - <description>
      data      <description>

`✓` = committed and pushed, `—` = no changes or not active.
