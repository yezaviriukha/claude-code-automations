Set up project `$ARGUMENTS`. Branch name: `feature/$ARGUMENTS`.

## Repos — edit these for your setup

| Letter | Name       | Path                    | Default branch |
|--------|------------|-------------------------|----------------|
| `f`    | `frontend` | `<frontend-repo-path>`  | `main`         |
| `m`    | `mobile`   | `<mobile-repo-path>`    | `main`         |
| `d`    | `data`     | `<data-repo-path>`      | `main`         |

## Step 1 — Ask which repos to set up
Ask the user as plain text in the chat:
> Which repos should get the branch `feature/$ARGUMENTS`?
> Type letters (e.g. `fd` for frontend + data):
>   `f` — frontend
>   `m` — mobile
>   `d` — data

Wait for the answer. Accept any combination of the letters.

## Step 2 — Check remote branches
Check all selected repos in one Bash call, with an echo label per repo:
`echo "frontend:" ; git -C <frontend-repo-path> ls-remote --heads origin feature/$ARGUMENTS ; echo "data:" ; ...`

If any label has output below it (the branch already exists): list those
repos, ask the user to delete the branches manually, and stop.

## Step 3 — Create branches
For each selected repo:
1. `git -C <path> checkout <default-branch> && git -C <path> pull`
2. If a local branch `feature/$ARGUMENTS` exists: `git -C <path> branch -D feature/$ARGUMENTS`
3. `git -C <path> checkout -b feature/$ARGUMENTS && git -C <path> push -u origin feature/$ARGUMENTS`

## Step 4 — Focus the editor on this project (if frontend was selected)
In `<frontend-repo-path>/tsconfig.json`, replace the project-specific entries
at the end of `"include"` with:
```json
"src/projects/$ARGUMENTS/**/*.module.ts"
```
so the editor compiles only the active project. This file is reset by `/end`
and never committed.

## Step 5 — Load context
Read in parallel:
- `<data-repo-path>/CLAUDE.md` — always
- `<data-repo-path>/projects/$ARGUMENTS/README.md` (if it exists)
- `<frontend-repo-path>/CLAUDE.md` (if frontend selected)
- `<mobile-repo-path>/CLAUDE.md` (if mobile selected)

## Step 6 — New project? (if data was selected)
If `<data-repo-path>/projects/$ARGUMENTS/` does not exist, ask the user:
> Project `$ARGUMENTS` does not exist yet in the data repo. Create it now?

If yes, create the folder with a short `README.md` (project name, purpose,
repos used).

## Step 7 — Summary
Print:

    Branch created: feature/$ARGUMENTS

    Repos:    frontend ✓   mobile —   data ✓

    Context loaded:
      ✓ data     — CLAUDE.md
      ✓ data     — projects/$ARGUMENTS/README.md
      ✓ frontend — CLAUDE.md
      — mobile   — CLAUDE.md  (not selected)

`✓` = done / read, `—` = skipped, with the reason (`not selected` or
`not found`).
