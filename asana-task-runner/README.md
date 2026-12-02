# Claude Asana Task Runner

Turns an Asana task into a ready-to-review change in Git — using Claude Code
in headless mode.

## How it works

1. I write a comment in an Asana task:
   ```
   @claude-do-this
   project: <project name>
   repos: frontend, mobile
   prompt: <what to change>
   ```
2. `run.bat` starts the PowerShell script. It finds the sprint sections
   *To Do*, *In Progress* and *Testing* through the **Asana REST API**.
3. It reads **my open tasks** in *To Do* / *In Progress* and their comments.
   Only **my own** trigger comments count, and the **last one wins**.
4. For each task it starts **Claude Code** (`claude --print`) with a prompt:
   1. read the [`agent-scope`](skills/agent-scope/SKILL.md) skill (safety rules),
   2. run [`/auto-start`](commands/auto-start.md) — check the input, create
      `feature/<project>` branches,
   3. make the change,
   4. run [`/auto-end`](commands/auto-end.md) — commit with an `[auto]`
      message and push.
5. The task moves to **Testing**.
6. **A person reviews** the branch, merges and releases it.

```
Asana comment ──► PowerShell script ──► Claude Code (headless)
                        │                    │ /auto-start → change → /auto-end
                        │                    ▼
                        │               feature branch pushed
                        ▼
                 task → "Testing" ──► human review ──► release
```

## Safety

- **Scope skill:** changes only inside the listed repos; no `CLAUDE.md`,
  settings or memory changes; no unrelated "improvements".
- **Limited tools:** `Bash(git*)`, `Read`, `Edit`, `Write`, `Glob`, `Grep`.
- **`AUTOMATION_FAILED`:** if the task is unclear or the project is not
  found, Claude stops and explains why — it doesn't guess.
- **Validation first:** repo names, project and prompt are checked before
  any branch is created; an existing branch stops the run.
- **Never commits to `main`/`master`.**
- **Lock file:** only one run at a time. **Log file** of every run.

## Engineering details

- Settings in `.env` — nothing secret in the code.
- Finds the **newest Claude Code** in the VS Code extensions folder, so it
  keeps working after extension updates.
- Forces **UTF-8**, so characters like ä, ö, ü and — don't break.
- **Why PowerShell and not MCP?** MCP servers were not allowed at work, so the
  script calls the Asana REST API directly.

## Results (April – November 2026)

- 59 tasks picked up → **48 completed** and pushed for review
- 7 tasks **stopped safely** with `AUTOMATION_FAILED`
- 1 other task error
- 3 setup errors (Claude Code not found after an update) → fixed by the
  automatic search for the newest version

## Setup (Windows)

1. Copy `.env.example` to `.env` and fill in your values.
2. Copy `commands/*.md` to `~/.claude/commands/` and `skills/agent-scope/`
   to `~/.claude/skills/`.
3. In `commands/auto-start.md`, set your repo paths.
4. Create sections in your Asana project, e.g. `Sprint – To Do`,
   `Sprint – In Progress`, `Sprint – Testing`.
5. Run `run.bat` (by hand or with Windows Task Scheduler).

**Tech:** PowerShell, Asana REST API, Claude Code CLI, Git
