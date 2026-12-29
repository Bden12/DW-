---
name: skill-authoring
description: Write, edit or split an EvoShard skill so it works in Claude Code, Codex and ChatGPT and stays cheap to load: short description and SKILL.md, side files, sync, ChatGPT zips. Use when adding or changing a skill, or when a skill or AGENTS.md has grown long.
---

# Skill authoring (one skill, three tools, little reading)

## Where things live
- **Source:** `.claude/skills/<name>/SKILL.md` (+ side files). Edit only here.
- **Codex copy:** `.agents/skills/` is generated: `python tools/sh/sync_skills.py`. Commit both trees.
  `--check` changes nothing and fails if the copy is stale or a description is over budget.
- **ChatGPT:** `python tools/sh/sync_skills.py --chatgpt <folder>` writes one zip per skill plus
  `evoshard-project.zip` (built from `AGENTS.md`). Upload under Plugins > Skills > Add > Upload from your
  computer. Re-upload only the skills that changed.
- **Agents:** `.claude/agents/*.md` (Claude Code only) stay thin: role, limits and tools. What they know goes in a skill, so other tools can use it (`studio-review`).
- **Shared rules:** `AGENTS.md` (every tool). `CLAUDE.md` is only `@AGENTS.md` plus Claude Code-only lines.

## What every session pays for, and how to keep it small
Each tool loads **every skill's description, every session**; the body loads only when the skill is used,
and side files only when the body sends you there. So:
1. **Description: one sentence of what + "Use when/for ..." with the words a user would say.** At most
   400 characters; all of them together under 10000 (raised from 7000; Codex keeps only about 8000, so past that
   it may drop skills from its list). `sync_skills.py` reports the total.
2. **`SKILL.md` body: what is needed on most runs**, about 6 KB at most: anchors (files, functions, Tuning
   names), the steps, the rules. No history, no long examples.
3. **Rare detail goes in a side file** (`kinds.md`, `LESSONS.md`, `more.md` ...) with a **one-line pointer** in
   `SKILL.md` that says what it holds and *when* to read it ("Read only the section for the type you are
   building"). Never two levels deep: side files don't point to other side files.
4. **`AGENTS.md` rules stay one line each** and name the skill or GDD page that holds the detail.
5. A lesson is one or two lines: what went wrong and the rule that prevents it. Drop lessons a later rule
   or script already enforces.

## Writing for every tool
- Frontmatter: `name` (same as the folder, lowercase with hyphens) and `description`. Nothing else is needed.
- Say commands as commands (`tools/sh/check.sh --smoke`), not as a Claude tool call. When a step needs a
  Claude Code tool (`advisor`, `list_sessions`, `publish_files`, background-job notices), `AGENTS.md`'s
  fallback line covers other agents; add a skill-specific fallback only if that line doesn't fit.
- ChatGPT can't run anything in the repo: a skill should still read as a useful checklist without the scripts.
- Paths on the owner's PC (`D:\CLAUDESF\...`) belong in the `setup` skill's Windows section, nowhere else.

## Adding a skill
1. Claim the step (`session-sync`). Copy the shape of a short skill (`settings-option`, `handoff`).
2. Write the description first; check no other skill's description already covers it (`grep -h ^description .claude/skills/*/SKILL.md`).
3. Add its name to the skills list in `AGENTS.md`.
4. `python tools/sh/sync_skills.py`, then ship per `verify-and-ship` (docs-only: unit tests alone).

## Lessons
- Step 120: 25 descriptions totalled about 10,000 characters, over Codex's skill-list budget, and four
  skills were 9-14 KB of mostly rare detail. Trimmed descriptions and side files cut both by a third or more.
