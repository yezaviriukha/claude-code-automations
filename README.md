# Claude Code Automations

AI tools I built with **Claude Code** for my daily work as a developer:
an automated task runner, slash commands and skills.

At work I maintain many client projects of one software product. Every change
touches up to **three repositories** (web app, mobile app, data / SQL), and
many tasks are routine. These tools take the routine part away, and a person
always reviews the result.

> The code in this repo is a **generic version**, rewritten for publishing.
> Company names, real repos, paths and data are removed.
> Some tools are only **described** here, because they depend on internal
> systems.

---

## Overview

| # | Feature | Type | Code here? |
|---|---------|------|------------|
| 1 | [Asana task runner](asana-task-runner/) | PowerShell + Claude Code (headless) | ✅ |
| 2 | [`/start`, `/end`](multi-repo-commands/) | Slash commands | ✅ |
| 3 | `/deploy` | Slash command | 📝 described |
| 4 | Skills | Claude Code skills | 📝 described (`agent-scope` ✅) |

---

## 1. Asana task runner ✅

**Problem:** routine tasks still need manual setup: read the task, create
branches in several repos, make the change, commit, push.

**What it does:** I write a comment with `@claude-do-this` in an Asana task.
The script finds these tasks through the **Asana API**, starts **Claude Code
in headless mode**, and Claude creates the branches, makes the change, commits
and pushes it. The task moves to *Testing*, and a person reviews it before
release.

**Safety:** a scope skill (work only in the listed repos), limited tools
(git, read, edit, search), an `AUTOMATION_FAILED` stop instead of guessing,
never commits to `main`, a lock file and a log.

**Result:** 59 tasks picked up → **48 completed**, 7 stopped safely
(April – November 2026).

→ [Details and code](asana-task-runner/)

## 2. `/start` and `/end` ✅

**Problem:** starting and finishing a project in three repos is many manual
git steps — and easy to get wrong.

**What it does:** `/start <project>` creates the same feature branch in the
chosen repos and loads the project context for Claude. `/end` checks that all
repos are on the same branch, writes the commit messages, commits, pushes and
switches back.

**Result:** no more manual routine. Now used by the whole team.

→ [Details and code](multi-repo-commands/)

## 3. `/deploy` 📝

**Problem:** creating a new client project from a standard template took many
manual steps in several systems.

**What it does:**
- Lists only standard templates that are ready, asks for the parameters
  (name, organization, users) and shows them for confirmation.
- Prints a filled-in **checklist** for the admin website (Claude can't log in
  there).
- Generates the **SQL** for the new database from templates, with backup and
  restore steps.
- Copies the web and mobile templates in **2 commits**: first a pure copy,
  then the changes — so the review shows a clean diff of what is really new.
- Stops for review before every commit; never prints passwords.

*Not published — it depends on internal systems.*

## 4. Skills 📝

**Commands vs. skills:** a command is started by the user; a skill is used by
Claude automatically when it is needed.

| Skill | What it does |
|-------|--------------|
| `agent-scope` ✅ | Safety rules for automated runs — [code](asana-task-runner/skills/agent-scope/SKILL.md) |
| `repo-config` | One place for repo paths, default branches and git rules, used by all commands |
| `sql-migration` | How to write an SQL migration file (header, location, examples). Claude writes it, a person runs it |
| `fetch-schema` | Downloads the database structure as JSON — one project or all of them — and generates a README per project. Credentials never pass through the chat |
| `password-hash` | Generates password hashes with an internal tool |
| Knowledge base | The data model, naming rules and features of our main project family — **so Claude knows what I know** |

**Security:** Claude is denied access to token and password files; every
commit needs confirmation.

---

**Tech:** Claude Code (CLI, headless mode, slash commands, skills),
PowerShell, Asana REST API, Git, Bitbucket, SQL, Python
