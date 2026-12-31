---
name: handoff
description: Write a short EvoShard handoff note (branch, step, what passed, what is left, which skill, a ready-to-paste prompt) so a fresh session can continue cheaply. Use when stopping mid-task, when a session grows long, or for "hand off" / "save where we are".
---

# Handoff

A long conversation is paid for again on every turn. A 10-line note and a fresh session cost much
less than carrying the history. Write the note **in the repo** (the next container is empty), keep
it short, and never paste logs or diffs into it.

## 1. Gather (no exploring)
- `git status -sb`, `git log --oneline origin/main..HEAD | head`: branch, what is committed.
- Step number and claim: `git log --grep=Claim -1 --format=%s`.
- What passed: the last `check.sh` totals you saw (copy the numbers, don't rerun).
- Anything in `/tmp` worth keeping (a saved Spire entry, a render) is lost with the container:
  commit it or say it must be regenerated.

## 2. Write `docs/handoff/<branch-or-step>.md`
Exactly this shape, one line per bullet:
```
# Handoff: Step NN - <task>
Branch: claude/<topic> (pushed: yes/no)   Base: main @ <short hash>
Model/effort suggested: <big|light>, because <reason>
## Done (verified)
- <thing> - <unit tests N, 0 failures | smoke PASS n | full PASS n>   (a check not run says "not run")
## Not done / rough
- <thing> - <file:function where to continue>
## Decisions already made (don't reopen)
- <decision> - <why, a few words>
## Next
1. <first action>  2. <second>
## Start with
Skills: <lean-session, session-sync, then ...>. Check needed: <test-scope row>.
```
Only list what the next session cannot learn from `git log` and the code. Link the GDD section
instead of copying it. Keep it under about 40 lines. Write it after the checks, never before: it
records what passed. "Decided" holds what the next session would otherwise re-ask or undo
(the user's choices first). If a skill's anchors or advice proved wrong this step, fix the skill
now, not in the note.

## 3. Commit, push, give the prompt
- Commit only the note (`Handoff: Step NN <task>`), push the branch, verify the push
  (`verify-and-ship` section 4). Do not merge unfinished work to `main`.
- Reply with the note's path, a one-line model/effort suggestion (`/model`, `/effort`) and a prompt
  the user can paste in a code block, in this shape and nothing longer:
  `Continue EvoShard step <N> <part>. Read docs/handoff/<step>.md first, then use the <skill> skill. Branch claude/<topic> (<merged to main / not merged>). Do: <first item under Next>.`
- A prompt that starts a *new* task (not this step's continuation) never hard-codes a step number: say "take the next free step number from `tools/sh/branches.sh`; name the plan row".
- Unfinished work never gets a `*` title: use `NEEDS YOU: start the next session for step <N>` (skill `front-desk`).
- Delete the note in the commit that finishes the step (it is a baton, not documentation).

## Lessons
- Put the decisions in the note. A fresh session otherwise re-derives them or asks the user again.
