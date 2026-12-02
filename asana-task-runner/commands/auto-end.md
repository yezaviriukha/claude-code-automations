Commit and push the changes. Project name: read it from the current branch
(remove the `feature/` prefix).

Use the repo paths and default branches from the table in `/auto-start`.

## Commit message pattern
- `frontend` + `mobile`: `[auto] Project <project> - <short description>`
- `data`: `[auto] <description based on the changed files>`

## Step 1 — Find the active repos (safety)
Run for all known repos:
`git -C <repo> branch --show-current`

Rules:
- A repo on its default branch (`main`/`master`) is NOT part of this run —
  skip it. **Never commit to a default branch.**
- A repo on a feature branch is active; remove `feature/` to get the project
  name.
- All active repos must be on the **same** `feature/<project>` branch. If they
  differ, or no repo is on a feature branch, follow the AUTOMATION_FAILED
  protocol (see the `agent-scope` skill) and stop.

Only use the active repos in the steps below.

## Step 2 — Review the changes
For each active repo: `git -C <repo> status && git -C <repo> diff HEAD`.
Look at tracked changes and new files to write the commit message. If an
active repo has no changes at all, skip it.

## Step 3 — Commit and push
Go through the active repos one by one (frontend → mobile → data).
For each repo with changes:
- `git -C <repo> add -A`, commit with the `[auto]` message +
  `Co-Authored-By`, then push.

## Step 4 — Switch back to the default branch
For the active repos only:
`git -C <repo> checkout <default-branch> && git -C <repo> pull`
