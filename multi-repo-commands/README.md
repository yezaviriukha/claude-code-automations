# Multi-repo commands: `/start` and `/end`

Claude Code slash commands for work that touches **several repositories at
once** — here a `frontend`, a `mobile` and a `data` repo. They keep all repos
on the same feature branch.

## `/start <project>`

- Asks which repos to use (`f` / `m` / `d`).
- Checks that the branch doesn't exist yet, then creates `feature/<project>`
  in every selected repo and pushes it.
- Points the frontend `tsconfig.json` to the active project, so the editor
  compiles only that project.
- Loads the project context for Claude (`CLAUDE.md`, the project README).
- Offers to create the project folder if it doesn't exist yet.
- Prints a short summary.

## `/end`

- Finds the active repos — all must be on the **same** feature branch.
- Reviews the changes and writes the commit messages.
- Resets `tsconfig.json`, so it is never committed.
- Asks for a `CHANGELOG.md` entry if shared code changed.
- Commits and pushes repo by repo, then switches back to the default branch
  and prints a summary.

## Setup

1. Copy `start.md` and `end.md` to `.claude/commands/` (in a project) or
   `~/.claude/commands/` (for all projects).
2. In `start.md`, replace the placeholders in the repo table
   (`<frontend-repo-path>`, …) with your real paths and default branches.

**Result at work:** no more manual git routine — now used by the whole team.
