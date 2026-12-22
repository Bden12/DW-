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

## Flaky bot checks (step 316)
- **A fixture's gear needs `"perk": ""` and `"wperk": ""`**: `SaveService._perk_from` / `_weapon_perk_from` roll a random perk
  (`rng.randomize()`) for any non-bought gear saved without the key, so every `--late` / `--spire` / `--region` run wore a
  different armor and weapon perk. A Bark Plate's *Rooted* halves shoves (the geyser threw 1.06 m, not 2.35: "geyser throws you
  clear"), and a weapon perk changed the damage race in the hidden Elite room ("hidden room cleared", "both hidden chests
  opened"). It showed in about 1 run in 6; after the fix 11 runs in a row were green. Refreshing a fixture: keep the keys.
- **The hidden Elite room again (step 392), another cause:** its plain Hexlantern can roll up to a Super Elite on Hard, which
  re-wards itself (25% of its HP every 7-9 s) faster than the bot kills it. Forced, both runs were still fighting at 300 s, so
  a longer limit was no cure. The bot run now pins that room's plain enemies to Normal, and fails when no enemy there loses
  HP for 30 s (or at 300 s), not at a flat 90 s. After it: 3 `--late` runs at once, all green.
- The guard phase retries if a slow frame lands the press too late (the bite was only blocked); the parry check no longer
  waits out its timeout after one miss. The `--smoke` field stall did not reproduce in 6 loaded runs: if it comes back, keep
  `.logs/smoke.log` (the FAIL line prints the waypoint, `near:` colliders and nav) before rerunning.
- To hunt a flake: loop `RERUN=1 check.sh --late` (without it a run that passed is skipped) saving `.logs/smoke.log` per run (it is overwritten), with 4 busy loops running to
  imitate other sessions; print the deciding values on every run, pass or not.
- **Aetherworks field stalls (step 328), two bot bugs, about 1 run in 2 (after the fix 3 in a row green):** (1) the bot skipped field enemies by
  `Crucible.below()`, which reads the dungeon's grid even in the field: a Hexlantern across that grid line was "not a
  target", so the bot swung between the pack waypoint and the enemy forever (stall at the pack, the bot 0.8 m off the
  waypoint). Dungeon-only checks now test `arena.zone == "dungeon"`. (2) The bot walked straight between a laser run's
  corridor and the field, through its walls (stalls beside the Yard run and at the route's end). `_run_aim` now
  enters and leaves only by the mouth, and `_walled_off` stops it targeting an enemy across a run's wall.
- **Skyreach field route (step 345), four causes, runs went from about 1 pass in 4 to 5 green in a row:**
  (1) *Enemies fell for ever.* No isle has a wall, so an enemy shoved or walking off sank out of reach and the bot chased it off the rim
  again and again (30-46 falls against a limit of 3). Game fix: `StarHazard._gap_enemies` gives a sunk enemy back at its `_home`
  (`Enemy.sky_return`); the bot also skips one already sinking (`SkyreachField.sinking`).
  (2) *Fights took the frame from a landing.* After the Dawn chain the bot fought the far isle's pack before `HookBot` judged its
  landing, then found itself 23 m from `to` and retried for ever; `HookBot.landing()` now keeps the hook step first.
  (3) *The first hook after the latch pull was lost.* `_pull_latch` can leave the Tool button held, so the hook's press was no new
  press; `HookBot` lets go a frame before it presses.
  (4) *A press released before a physics tick is never seen* (the bot runs per render frame): `HookBot` holds it until a tick ran.
  A chain that still breaks is started again from its first hook (`_hook_rewind`), as a player would. Diagnostics stay in:
  `FALL #n` lines (waypoint, where from, what it chased), `hook miss #n` (pick, pull, `Starhook.last_end`), `hook chain press`
  (seconds of hang left, about 0.58 of 0.6) and `hook landed .. m off`. `--at wpN` now grants the Starhook when the skipped part held the altar.
  The tool press has a design catch: a pull target in the cone takes the press (1.5 s cooldown) before the zip, so a miss with
  `last end: pulled ...` is the game working, and the retry (after the cooldown) hooks.
- The stall dump prints `bot walk:` (which `_walk_to` branch ran, where it aimed, the last fight gap), what the bot's
  body touches, and each pack enemy still up with its state. A bot pinned at the waypoint's arrival radius means two
  branches are taking turns. `--at wpN` (any `--region`) drops the bot on field waypoint N-1 to replay from there; later
  steps may fail because the skipped ones did not happen.
