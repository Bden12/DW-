---
name: handoff
description: End a ShardFall session cleanly - write a short note to docs/handoff/<step>.md (what passed, what is left, decisions already made, which skill to start with) and give the user a prompt to paste into a fresh session. Use when a step is done or half done and the next part is self-contained, when the conversation has grown long, or when the user asks to hand off, continue elsewhere or save usage.
---

# Handoff

A fresh session starts cold and re-reads everything. A short note and a short prompt let it skip that.
Write it once, at the end of the step, after the checks (never before: it records what passed).

## 1. Write `docs/handoff/<step>.md`
`<step>` is the step number from `tools/sh/branches.sh` (e.g. `43`), or `<step>-<part>` for a
sub-step (`43-field`). Keep the note under about 40 lines; link to the GDD and skills, never copy them.

```
# Handoff: step <N> <part> - <one-line title>
Branch: claude/<topic>   Last commit: <short sha>   Merged to main: yes/no

## Passed
- <check run> : <result, with the real counts>      (unit tests, which bot run, renders looked at)

## Left
- [ ] <next piece, concrete: file or function, what it must do>
- [ ] <known rough spot, with where it shows>

## Decided (do not reopen)
- <decision> - <why, in a clause>                   (user's choices first, then design choices)

## Start with
Skill: <skill name>   Anchors: <the files/functions named in that skill's Anchors table>
Model: <lighter or bigger, one line why>   GDD: <file and heading>
Checks needed: <test-scope row for what is left>
```

Rules:
- Only facts: what was run and what it printed. A check that was skipped says "not run".
- "Decided" holds what the next session would otherwise re-ask or undo. Leave out anything the code
  or GDD already says.
- If a skill's anchors or advice turned out wrong this step, fix the skill now, not in the note.

## 2. Commit it
Commit the note with the step's other work (or alone: `Add handoff for step <N>`), then follow
`verify-and-ship` for the push; merge to `main` only if the step's checks passed. A half-done step
stays on its branch, and the note says so (`Merged to main: no`).

## 3. Give the user the prompt
Print it in a code block, ready to paste, in this shape and nothing longer:

```
Continue ShardFall step <N> <part>. Read docs/handoff/<step>.md first, then use the <skill> skill.
Branch claude/<topic> (<merged to main / not merged>). Do: <the first item under Left>.
```

Add one line saying which model and effort suit it (`/model`, `/effort`).
