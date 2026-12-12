---
name: balance-pass
description: Run a ShardFall balance pass the cheap way - the hits-to-kill table first (seconds), then three Spire-only balance runs, read against the GDD 09 targets, with small tuning changes recorded in the GDD. Meant for a lighter model. Use after a dungeon, boss, enemy-stat or damage change, for "is this too hard/easy", or when a new region's numbers need checking.
---

# Balance pass

Mechanical work: measure, compare with the targets, nudge, record. Suits a lighter model and low
effort. Anything that needs a new design (a room's layout, a boss's phases) is not tuning: stop and
tell the user. Read `test-scope` for run details, `lean-session` for how to read logs.

## 1. Hits table (seconds)
`$GODOT --headless --path . --script res://tools/hits_table.gd` (`. tools/sh/env.sh` first). It needs
`user://bot_spire_entry.json` for the Spire stages: if missing, run `tools/sh/check.sh --full` once.
- Minimums (GDD 09, step 45 C): weak fodder 2 hits, every other regular kind 3, Elites 8, on the
  strongest combo swing without a crit. The table prints a count of flagged rows; **fix to 0**
  before any bot run.
- Levers, smallest first: `Tuning.KIND_HP`, `Tuning.ROLE_HP`, `VARIANT_MULTS`. Bosses are left alone.

## 2. Three Spire-only runs
Only after the table is clean and `check.sh` unit tests pass:
```
for i in 1 2 3; do $GODOT --headless --path . --script res://tools/balance_run.gd -- --spire > run$i.log & done; wait
python3 tools/balance_report.py run*.log
```
Run in the background and wait for the job's own notice; one watcher only. Put logs in the
scratchpad, not the repo. Normal only: the `--spire` Hard run starts without forge or evolution, so
ignore its Hard numbers (judge Hard with `-- --full` x3, only when Hard changed). Bosses: use 6 runs
(two batches of 3), since one run swings on how many blows reach the bot.

Sanity first: "Normal run" time is not -1 and the Normal rooms (`N:a` ...) appear.

## 3. Read against GDD 09
Compare the **skilled** player column (not the bot) with the targets in GDD 09 "Balance model" and
the latest "Balance pass" section (`grep -n "### Balance pass" docs/gdd/09-world-dungeons.md`):
- damage per room, would-be KOs and disks used (a run should use about 1-4 HP disks);
- time to kill by rank, hits to kill (bot runs about twice the table);
- bosses at a person's pace (`PERSON_PACE`); `tools/boss_hits.gd` for blow sizes.
A room is out of band if it misses its target by more than about 25%; closer is noise.

## 4. Tune small
- One lever per problem, moved by at most about 15-20% a go: enemy count in a wave (+-1), a
  `Tuning` multiplier, one cooldown. No new mechanics, no layout changes.
- Rerun the 3 runs once after the batch of edits (never after each). Two reruns without converging:
  stop, report the numbers, and ask the user.
- Changes that touch saves, the boss rules or Hard's scaling are not tuning: ask first.
- Before merging, the wider check from `test-scope` (`check.sh --full`) once.

## 5. Record
Add a "Balance pass (step N)" section to `docs/gdd/09-world-dungeons.md` in the style of the earlier
ones: a short table of medians (before/after), the changes made with their values, what is still
open. Keep it under about 20 lines. Then follow `verify-and-ship`.
