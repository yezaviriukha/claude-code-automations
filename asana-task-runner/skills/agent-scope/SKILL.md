---
description: Scope and guardrails for automated (headless) task runs — all work must stay inside the repos listed in the task
user-invocable: false
---

# Agent Scope

Defines the boundary for Claude when it runs a task picked up by the Asana
task runner. Read this at the start of every automated run, before touching
any file.

## When this applies

Automated (headless) runs. The task arrives with three inputs:
`project`, `repos` (the repos you may work in) and `prompt`.
The flow is always `/auto-start` → do the work → `/auto-end`.

## The rule

**Every change you make must live inside the repos listed in `repos`.**

The known repos and their paths are defined at the top of `/auto-start`.

- Only create, modify or delete files inside the repos named in `repos`.
- Never write, change or delete anything outside those repos — no other
  folders, no user home, no system files, no temp files left behind.
- Everything you did must be visible in the git diff of those repos. If a
  change would not show up there, do not make it.
- Even inside those repos, do NOT modify any `CLAUDE.md` files, do NOT modify
  any `.claude/settings.json` files and do NOT save anything to memory.

## Also

- **No unrelated changes.** Implement only what the task asks. Mention any
  improvement you notice; do not implement it.
- **Missing routine details are not blockers — follow the existing pattern.**
  If the task doesn't say a field's type, UI, validation or option list, copy
  the nearest existing element of the same kind (for example, an existing form
  field across the database, web and mobile code). Follow the project's
  conventions instead of asking or failing.

## When something goes wrong

Fail only on a **real blocker** — the target is unknown or contradictory, a
referenced commit or file is missing, or the change cannot be placed at all.
Do **not** fail just because a routine detail was missing (follow the existing
pattern instead — see above). On a real blocker, STOP and output exactly this
on its own line:

```
AUTOMATION_FAILED
```

and then, on the next line, explain in detail what went wrong and why.
