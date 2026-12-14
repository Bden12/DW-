---
name: test-scope
description: Pick and run the narrowest ShardFall check a change needs - unit tests, the quick bot (camp + field), the Spire-only bot (--spire, from a saved entry), the full playthrough, and the balance pass in Spire-only or full form - and read their results. Use before running any bot or balance run, when iterating on dungeon, room, enemy or balance changes, or when asked how to test something faster.
---

# Test scope: run only what the change can affect

A full bot run replays camp, the whole field, the Spire, the forge, evolution, saves and Hard
(about 10-15 minutes). Most changes touch one of those. Run the narrowest check that covers the
change while iterating, and the wider one once, at the end, before merging.

## The ladder
| What changed | While iterating | Once before merging |
|---|---|---|
| Docs, text, tests, tools | `tools/sh/check.sh` (unit tests) | same |
| Camp, menus, HUD, field, field packs | `check.sh --smoke` (camp + field, stops at the Spire gate, ~2 min) | same |
| Spire rooms, waves, hazards, secrets, bosses, enemy stats | `check.sh --spire` (the Spire alone, ~4 min) | `check.sh --full` |
| Forge, evolution, saves, Hard, anything spanning areas | `check.sh --full` | same |
| Enemy HP, defence, player damage, weapons (hits to kill) | `tools/hits_table.gd` (seconds) | a `--spire` balance pass |
| Enemy counts, damage, cooldowns (how hard a room is) | `balance_run.gd -- --spire` ×3 | `balance_run.gd -- --full` ×3 |

`check.sh` starts the unit tests, the bot and the title bot together (separate save files), so a
run takes as long as its slowest part, not the sum. A red unit test no longer stops the bot: read
the unit line first and discard the bot result if it is red for a reason you are about to fix.
Never start `--full` while iterating; use the narrowest row of the ladder until the last run.

## SMOKE_TIME_SCALE: a faster bot while iterating
`SMOKE_TIME_SCALE=3 tools/sh/check.sh --smoke` runs the game 3x faster: the quick run took 2m33s
against 4m37s at 1x, `--spire` 5m30s -> 2m57s, `--full` 10m32s -> about 6m; all green (`--full`
103 PASS). Higher is no faster (6x took 2m31s): physics still ticks 60 times per game second, so
only the per-frame cost shrinks. The bot re-applies the scale every frame because player hitstop
resets `Engine.time_scale` to 1.0 after each hit. Larger steps may let the bot slip past hazards
or telegraphs it meets at 1x and the damage-per-room numbers differ a lot, so use it as a pre-check
while iterating, never for balance, and run the check that decides a merge at normal speed.

## Debugging the bot
- `SMOKE_DUMP=1` prints the tree state at each phase change (paused, menu open, zone, damage
  events, time scale, game time). A menu left open pauses the tree, and then every check that needs
  the world to act on the player fails while the ones that pass when nothing happens still pass:
  that was the whole post-dungeon cascade once (a waystone's menu, an evolution cinematic).
- `SMOKE_START=<phase> SMOKE_STOP=<phase> ... -- --full` runs a few phases in seconds. Stop before
  `ko`: it needs the dungeon and hangs without it.
- The run's cap is game time (`MAX_GAME_SECONDS`, summed deltas), not frames, so it is the same
  length on any machine. After a merge that adds a `class_name`, run `tools/sh/import.sh` or
  nothing parses.
- One `check.sh --full` (parallel unit, bot and title runs) once hung in the dungeon walking at a
  loot item for 25 minutes; the same code passed alone. If it recurs, rerun the bot by itself.

## --spire: the dungeon on its own
- `tests/smoke_arena.gd -- --spire` loads the player as a full run walked into the Spire (level,
  gear, disks, tech): this machine's `user://bot_spire_entry.json` (`SmokeArena.SPIRE_ENTRY`) if a
  full run wrote one, else the committed `tests/fixtures/spire_entry.json`
  (`SmokeArena.spire_entry_path()`). So `--spire` works in a fresh container with no full run.
  It goes straight to the region, through the gate, and plays the Spire route; only the dungeon's
  checks are reported (`SPIRE_CHECKS`). `hits_table.gd` and `boss_hits.gd` use the same fallback.
- A full run (`--full`, or a full balance run) writes the machine's entry as it leaves the field.
  **Refresh the fixture** when the field, the player's growth or loot changes, so it stays a fair
  picture of who walks in: run `check.sh --full`, then
  `cp ~/.local/share/godot/app_userdata/ShardFall/bot_spire_entry.json tests/fixtures/spire_entry.json`
  and commit it. (A stale machine entry shadows the fixture: delete it to test from the fixture.)
- A field change can't be checked with `--spire`; a Spire change can't be signed off with
  `--smoke` (it stops at the gate).

## Hits to kill: work it out, don't count it
`$GODOT --headless --path . --script res://tools/hits_table.gd` puts the player's weapon hit
(`DamageCalc.physical`: weapon attack + STR, tech, the swing's combo multiplier, the enemy's
defence and resistance) against every regular kind's HP by rank, at the stages that meet them:
the starter kit at Lv 1 and 3, the Spire entry save at its level and at Lv 13, and Hard's start.
It flags any below the GDD 09 minimums (weak fodder 2, the rest 3, Elites 8, on the strongest
combo swing without a crit). Tune `Tuning.ROLE_HP` / `KIND_HP` / `VARIANT_MULTS` against it, then
confirm how rooms feel with a balance pass. It needs the Spire entry save for the Spire stages.

## Balance runs
- `$GODOT --headless --path . --script res://tools/balance_run.gd -- --spire > runN.log` plays the
  Normal Spire, then sets Hard up and plays the Hard run (no camp, field or the in-between checks).
  `-- --full` adds camp, the field and every later phase (needed for field numbers). Run three
  at once (`&` each, one `wait`), in the background, and wait for the job's own notice.
- `python3 tools/balance_report.py run*.log` prints medians: time to kill, **hits to kill**
  (fewest and median, and the biggest single blow as a share of max HP), damage per room for the
  bot, a dodger and a skilled player (dodges, guards, parries, avoids 85% of traps), trap damage per room, would-be KOs and disks, levels,
  loot, economy. The targets are for the **skilled** player; compare against GDD 09 (Balance
  model, Balance pass: targets and minimum hits).
- A `--spire` balance pass judges **Normal** only. Its Hard run starts without the forge and
  evolution a full run gives (no Prime +3, no evolved form), so its Hard numbers run far high;
  judge Hard with `-- --full`.
- The bot's hits to kill run about twice the table's (it mixes weak swings, blocked blows and
  chip damage); use the table for minimums, the bot for what a fight feels like.
- **Bosses:** the bot kills them far faster than a person and spends much of the fight in their
  openings, so `balance_report.py` judges a boss room "at a person's pace" (damage per second of the
  boss attacking, pooled, times a person's attacking time; `PERSON_PACE`), and the Leviathan reports
  the aimed blows the bot walked out of. One run swings by how many blows reach the bot: use 6
  Spire-only runs (two batches of 3). `tools/boss_hits.gd` prints each blow's size (step 47).
- Sanity-check before trusting it: the "Normal run" time must not be -1 and Normal rooms (`N:a`…)
  must appear. -1 means the Normal Spire never ran (e.g. no `--full`/`--spire`).

## Rules that save time
- Run a bot once per change set; batch edits first. Start it in the background and wait for its
  own completion notice; never attach a second watcher.
- Read the summary lines (`check.sh` prints failures and counters); grep logs, never cat them.
- The bot is immortal in the dungeon: KOs in the report are simulated from the damage it took.
