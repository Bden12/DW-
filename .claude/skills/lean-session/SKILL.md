---
name: lean-session
description: Work an EvoShard step on as little usage as possible: skill anchors instead of exploring, small render crops (peek.py), only the checks that can tell you something, when to start fresh. Use at the start of every task, and whenever asked to save usage, tokens or cost.
---

# Lean sessions

Everything read into the conversation is carried through every later turn, so what you read
early costs the most. Spend on deciding and making, not on finding things out again.

## Before starting
- **One task per session.** If this session already holds unrelated history, say in one line that
  a fresh session would be cheaper and give the prompt (e.g. "Build step 40 from GDD 17 using the
  creature-model, enemy-kind and dungeon skills"). Carry on only if the user says to.
- **Suggest the model for the task in one line** (the user switches it with `/model`, effort with
  `/effort`): the bigger model and higher effort for design-heavy work (a new kind, dungeon, boss,
  system); a lighter model and lower effort for mechanical work (docs, regenerating sheets,
  retuning numbers, a bug with a known cause, applying a pattern that has a template).

## Finding where things go
- **Read the task skill's Anchors table first** (enemy-kind, creature-model; others as they gain
  one). It names every file and function a change touches and the commit to copy. Open only
  those spots, with `grep -n` plus a `sed -n` range, never a whole large file.
- **Don't read an old commit's full diff.** If you need the template, look at one file of it:
  `git show <commit> -- <path> | head -80`.
- Read the GDD section for the step only: `python3 tools/sh/gdd.py 09` lists a page's headings with
  sizes, `gdd.py 09 "field areas"` prints that section alone (`--head` for its first 40 lines;
  `gdd.py "field areas"` searches every page). Never read a whole GDD page (some are 80 KB).
- Ask for exactly the lines you need: `grep -n pattern file | head`, `sed -n a,bp`. Never cat a
  log; grep it.

## Looking at renders
- Render as usual (`render.sh`), then look at a crop: `python3 tools/sh/peek.py <png>`
  - model sheet: front + game camera by default; `--panels 4` for the game camera alone;
  - filmstrip: `--row N --every 2` for one move at half the frames;
  - screenshot: `--width 800`, or `--crop x0,y0,x1,y1` (fractions) for the part that matters.
- Open the full image only when judging the model itself, and once at the end.
- One model iteration is often enough: fix what is clearly wrong, don't chase polish the user
  didn't ask for.

## Checks
- **Use `tools/sh/check.sh`**, never Godot directly for tests: it prints only failures, totals and
  the bot's counters (it also sets the flags and folders the runs need). Logs: `.logs/unit.log`, `.logs/smoke.log` in this worktree.
- Run what the change needs, once (AGENTS.md Checks; `python3 tools/sh/scope.py` names it): unit tests
  while iterating on logic; the bot run scope.py names at the end only, never `--full` "to be safe". Start it in the background, do the docs meanwhile, and wait for its own notice.
- While iterating run only the related tests: `check.sh --only <part of the test file's name>`; the whole suite
  once, at the end (`main` moved afterwards: `verify-and-ship` section 4). Never rerun a check to see its output: read the log.
- Tests after each tiny edit are wasted: batch edits, then test.
- Before trusting a tool's numbers, sanity-check one (step 39: the benchmark's scenarios all gave the
  same counts because it no longer loaded the field).

## Writing
- Make edits with targeted replacements (Edit, or a short Python replace), not by reading and
  rewriting whole files.
- Do all docs in one pass at the end (GDD, backlog row, READMEs, skills).
- Keep messages to the user short: what was done, the real counts, what is rough.

## Keep the anchors true
When a step moves a spot an Anchors table names, or teaches a lesson that cost a cycle, fix the
skill in the same commit: that is what lets the next session skip the search.
