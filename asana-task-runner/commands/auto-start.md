Set up the project from the task context. Branch name: `feature/<project>`.

## Repos — edit these for your setup

| Name       | Path                    | Default branch |
|------------|-------------------------|----------------|
| `frontend` | `<frontend-repo-path>`  | `main`         |
| `mobile`   | `<mobile-repo-path>`    | `main`         |
| `data`     | `<data-repo-path>`      | `main`         |

Context provides: `project`, `repos` (the repos to work in) and `prompt`.

## Step 0A — Load context
Always read:
- `<data-repo-path>/CLAUDE.md`
- `<data-repo-path>/projects/<project>/README.md` (if it exists)

If `frontend` is in repos: `<frontend-repo-path>/CLAUDE.md`
If `mobile` is in repos: `<mobile-repo-path>/CLAUDE.md`

## Step 0B — Validate
On any failed check below, follow the AUTOMATION_FAILED protocol (see the
`agent-scope` skill): output `AUTOMATION_FAILED` on its own line, then explain
in detail what failed and why. Do NOT continue.

1. All names in `repos` are known (see the table above). If any is not
   recognized — fail.
2. The project exists in the listed repos (look for its files or folders).
   If the project is not recognizable — fail.
3. The prompt is clear, logical and possible to do in this project. If
   anything is unclear or does not make sense — fail.

Only continue to Step 1 if all checks pass.

## Step 1 — Check remote branches
Run ONLY in the repos listed in `repos`:
`git -C <path> ls-remote --heads origin feature/<project>`
If the branch already exists in any repo — follow the AUTOMATION_FAILED
protocol and name the repos that have it. Do NOT continue.

## Step 2 — Create branches in the listed repos only
Use ONLY the repos from `repos`. Do NOT touch any other repo.
For each repo, in order (on any error, follow the AUTOMATION_FAILED protocol):
1. `git -C <path> checkout <default-branch> && git -C <path> pull`
2. If a local feature branch exists: `git -C <path> branch -D feature/<project>`
3. `git -C <path> checkout -b feature/<project>`
4. `git -C <path> push -u origin feature/<project>`
