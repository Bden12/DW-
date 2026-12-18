---
name: docs-sync
description: Bring ShardFall's overview docs up to date with main (README, ROADMAP progress, GDD index and glossary, finished plans, stale facts in AGENTS.md and skills). Use when docs lag, after a batch of steps or a playtest round, or when asked to update the docs.
---

# Docs sync

The GDD pages are updated by each step itself (`verify-and-ship`). This skill is for the **overview** docs that
no single step owns, which fall behind.

## 1. Find what's behind (one command per doc, no reading yet)
```
for f in README.md docs/ROADMAP.md docs/gdd/README.md AGENTS.md docs/PLAN-*.md; do
  echo "$f: $(git log -1 --format='%ad %h' --date=short -- $f)"; done
git log --format=%s <oldest hash above>..origin/main | grep -v '^Merge\|^Claim'
```
The subject lines are the source. Open a file only when a subject line isn't enough to write the sentence.

## 2. What each doc should say
| Doc | Keep current |
|---|---|
| `README.md` | "Where it stands" bullets (one line per system, no step numbers in prose), the "Running it" walkthrough only where the player's route changed, controls |
| `docs/ROADMAP.md` | the **Progress** paragraph at the top (date, latest step, what landed, grouped); move finished items to "Built"; leave the plan text below alone |
| `docs/gdd/README.md` | the section table (every `docs/gdd/NN-*.md` listed) and the **Glossary** (modes, currencies, new terms) |
| `docs/PLAN-*.md` | row Status cells: `python3 tools/sh/plan_tick.py` (dry run), then `--write` ticks every row whose `Step N: ... (plan row X)` is on `main`; a row it skips as in two plans gets ticked by hand. Then a status line at the top: `Status: done (steps A-B)`, or the open items. Don't delete plans; they are history |
| `AGENTS.md` | the skills list matches `ls .claude/skills`; standing decisions still true; `python tools/sh/sync_skills.py --check` passes |
| skill `setup` | the test count (`tools/sh/check.sh` prints it) |

## 3. Write
- Same voice as the doc: plain words, short lines, real numbers, no marketing.
- Group by player-facing area (combat, items, UI, modes), not by step.
- Edit only the parts above; don't rewrap or reorder others' text (`session-sync` shared-file rule).
- Check every claim against `main`, not against a branch or a plan.

## 4. Ship
Docs only: unit tests alone (the `guard_bash` hook blocks bot runs). Commit as
`Docs sync to step N: README, roadmap, GDD index` and merge per `verify-and-ship`.

## Lessons
- Dec 15 2026: the README stopped at step 70 and the roadmap at 78 while `main` reached 116; the glossary
  still listed three modes after Nightmare shipped. Run this after every playtest round or ~15 steps.
