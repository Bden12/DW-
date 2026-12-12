---
name: handoff
description: Write a short handoff note so the next ShardFall session can start fresh and cheap - branch, step number, what passed with real counts, what is left, which skill to start with, and a ready-to-paste prompt. Use when stopping mid-task, when the session has grown long, before suggesting a fresh session, or when the user says "hand off", "continue in a new session" or "save where we are".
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
- <thing> - <unit tests N, 0 failures | smoke PASS n | full PASS n>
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
instead of copying it.

## 3. Commit, push, give the prompt
- Commit only the note (`Handoff: Step NN <task>`), push the branch, verify the push
  (`verify-and-ship` section 4). Do not merge unfinished work to `main`.
- Reply with the note's path and a prompt the user can paste, for example:
  `Continue Step 63 from docs/handoff/step63.md on branch claude/<topic>. Use lean-session and session-sync first.`
- Delete the note in the commit that finishes the step (it is a baton, not documentation).

## Lessons
- Put the decisions in the note. A fresh session otherwise re-derives them or asks the user again.
