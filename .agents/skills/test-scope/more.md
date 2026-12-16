# Test scope: debugging the bot and balance runs

Part of the `test-scope` skill; `SKILL.md` says when to read this.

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
