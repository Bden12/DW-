---
name: test-scope
description: Pick and run the narrowest ShardFall check a change needs (unit tests, quick bot, --spire bot, full playthrough, balance runs) and read the results. Use before any bot or balance run, when iterating on dungeon, enemy or balance changes, or to test something faster.
---

# Test scope: run only what the change can affect

**Ask the table first:** `python3 tools/sh/scope.py` prints the run(s) this branch's changed files need
(or pass file paths). The Bash hook uses the same table, so it questions a run wider or narrower than that.
A full bot run replays camp, the whole field, the Spire and every later phase (10-15 minutes) and
**never plays region 2 or 3**. Most changes touch one area: run that area's mode. A change that spans
two of field / Spire / late phases in region 1 gets `--split` (the three side by side, ~5 min); after
merging several branches, run what scope.py names for the merged files. `--full` is only for the four
`FULL_ONLY_CHECKS` (below); the hook blocks it otherwise (`FORCE_CHECK=1` overrides).

## The ladder (scope.py's table)
| What changed | Run (while iterating and before merging) | Time |
|---|---|---|
| Docs, text, skills, tools, unit tests | `tools/sh/check.sh` (unit tests) | ~3 min |
| Camp, menus, HUD, field, shops, loot, items, the player, title | `check.sh --smoke` (camp + field, stops at the Spire gate; + title bot) | ~4 min |
| Spire rooms, waves, secrets, Sluiceguard, boss uniques, the dungeon framework | `check.sh --spire` (the Spire alone, from the entry fixture) | ~5 min |
| Forge, evolution, saves, Hard / difficulty, elite traits, statuses, KO | `check.sh --late` (only the phases after the Spire, from the entry fixture) | ~3 min |
| Leviathan, floor hazards, elite traits, shared enemy code (`scripts/enemies/` outside a region) | `--spire` while iterating, then `--split` once | |
| Region 2 dungeon (Blightroot Hollow, its courses, its bosses) | `check.sh --region gloamfen --at dungeon` | |
| Region 2 siege (`rot_*`); the shared `gate_siege`/`siege_lane` (both regions) | `--region gloamfen --at siege` (+ `--region aetherworks --at siege`) | 3 min |
| Region 2 field, or two of its parts | `check.sh --region gloamfen` (whole route) | 8 min |
| Region 3 (Aetherworks, the Crucible, robots); its Lockdown Siege alone: `--at siege` | `check.sh --region aetherworks` (`--at dungeon` plays every room and all three bosses: ~1130 game s, ~20 min wall; region runs time out at 1500 s, `REGION_TIMEOUT=<s>` overrides; a progress `beat` line prints each game minute) | ~20 min |
| Region 4 field (Skyreach Isles) or its framework; a sanctum, the citadel or the master alone: `--at sun`, `moon`, `star`, `citadel`, `orrery` | `check.sh --region skyreach` | field ~1-8 min |
| Specimen Zero (the Crucible's boss) alone, from the lift's landing | `check.sh --region aetherworks --at boss` | |
| Region 1 across two of field / Spire / late | `check.sh --split` (smoke, spire, late and the title bot side by side) | 5.5-7 min |
| The `FULL_ONLY_CHECKS` (all kinds met, the first clear's Prime drop, Hard unlocked by it, a fresh field next trip): how a run carries from one area into the next | `check.sh --full` (one playthrough), with `FORCE_CHECK=1` | ~14 min |
| Enemy HP, defence, player damage, weapons (hits to kill) | `tools/hits_table.gd` (seconds), then a `--spire` balance pass | |
| Enemy counts, damage, cooldowns (how hard a room is) | `balance_run.gd -- --spire` ×3 | |

Shared tables (`Tuning`, `Enums`, `EnemyProfiles`, `Encounter`, `SliceContent`) follow the other files
changed with them: a region-3 enemy's `Tuning` row needs `--region aetherworks`, not `--full`.
A region change does not need `--smoke` or `--full` "to be safe" unless scope.py names region-1 files too.
Logs are per worktree: `check.sh` writes `.logs/<kind>.log` in this worktree (`$SF_LOGS`, `tools/sh/env.sh`;
git-ignored) and prints their paths last. Never read or write a fixed `/tmp/*.log`: on Windows every worktree shares one
`/tmp`, and in playtest 4 two sessions read each other's results that way (step 359).
When scope.py names `--at <part>` (files only that part plays), the hook blocks the whole route; a new
region's dungeon gets its own `--at dungeon` rule in `scope.py` RULES once the bot can start there.
When a new area or file family appears, add its rule to `RULES` in `tools/sh/scope.py`. A new bot
check goes in the list of the mode that computes it (`QUICK_CHECKS`, `SPIRE_CHECKS`, `LATE_CHECKS`,
or `FULL_ONLY_CHECKS` if it needs two areas in one run): `scope.py --test` (run by `check.sh`) fails
on a check in no list, which would otherwise only ever be reported by `--full`.

`check.sh` starts the unit tests, the bot and the title bot together (separate save files), so a
run takes as long as its slowest part, not the sum. A red unit test no longer stops the bot: read
the unit line first and discard the bot result if it is red for a reason you are about to fix.
Never start `--full` while iterating, and never as a default "to be safe": run what scope.py names.

## Flaky bot checks (step 316)
- **A fixture's gear needs `"perk": ""` and `"wperk": ""`**: `SaveService._perk_from` / `_weapon_perk_from` roll a random perk
  (`rng.randomize()`) for any non-bought gear saved without the key, so every `--late` / `--spire` / `--region` run wore a
  different armor and weapon perk. A Bark Plate's *Rooted* halves shoves (the geyser threw 1.06 m, not 2.35: "geyser throws you
  clear"), and a weapon perk changed the damage race in the hidden Elite room ("hidden room cleared", "both hidden chests
  opened"). It showed in about 1 run in 6; after the fix 11 runs in a row were green. Refreshing a fixture: keep the keys.
- The guard phase retries if a slow frame lands the press too late (the bite was only blocked); the parry check no longer
  waits out its timeout after one miss. The `--smoke` field stall did not reproduce in 6 loaded runs: if it comes back, keep
  `.logs/smoke.log` (the FAIL line prints the waypoint, `near:` colliders and nav) before rerunning.
- To hunt a flake: loop `check.sh --late` saving `.logs/smoke.log` per run (it is overwritten), with 4 busy loops running to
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

## --split: region 1 side by side
`check.sh --split` starts the unit tests, the title bot, `--smoke`, `--spire` and `--late` together
(4 cores; separate save files and logs `.logs/smoke.log`, `.logs/spire.log`, `.logs/late.log`). First
timing (step 242): 324 s wall against 822 s for `--full`; unit 182 s, smoke 308 s, spire 324 s, late
128 s, title 28 s; all green. Second run 400 s (main had grown). A bot that never started (a new
`class_name` after a merge: run `tools/sh/import.sh`) prints `FAIL - no results`, not a quiet 0/0. Each bot is killed after 1200 s and reported `TIMED OUT`: rerun that
one alone. A parallel `--full` once hung (`more.md`); if a `--split` part hangs, note it here.

## --late: the phases after the Spire
`check.sh --late` loads the Spire entry fixture, seeds its first clear and a Spire Core, and plays only
disks, lightning tiles, floor hazards, KO, ward / summon / volatile, guard and parry, statuses,
arsenal, shots, forge, evolution, save and Hard (the hidden room). It reports `LATE_CHECKS` only
(not the clear's own checks, which it seeds). About 2 minutes of bot time.

## SMOKE_TIME_SCALE: a faster bot while iterating
`SMOKE_TIME_SCALE=3 tools/sh/check.sh --smoke` runs the game 3x faster: the quick run took 2m33s
against 4m37s at 1x, `--spire` 5m30s -> 2m57s, `--full` 10m32s -> about 6m; all green (`--full`
103 PASS). Higher is no faster (6x took 2m31s): physics still ticks 60 times per game second, so
only the per-frame cost shrinks. The bot re-applies the scale every frame because player hitstop
resets `Engine.time_scale` to 1.0 after each hit. Larger steps may let the bot slip past hazards
or telegraphs it meets at 1x and the damage-per-room numbers differ a lot, so use it as a pre-check
while iterating, never for balance, and run the check that decides a merge at normal speed.

## Debugging the bot, balance runs (in `more.md`)
Read `more.md` when a bot run fails in a way its log doesn't explain, or before a balance run (skill `balance-pass`).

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

## --region <key>: a later region on its own
- `check.sh --region gloamfen` runs `tests/smoke_arena.gd -- --region gloamfen`: the bot loads
  `RegionDef.entry_fixture()` (`tests/fixtures/<key>_entry.json`, a player as they arrive after the
  previous region's boss: Lv 11, Spire cleared, region 1's stone and siege done), travels straight
  into the region (no camp, no region 1) and reports only that region's checks (`_report_region`).
- `--at <point>` picks the start (`REGION_STARTS` in the bot: `field`, and `siege` for Gloamfen: the three idols
  lit, the causeway up, the player at its end, about 3 min, 9 checks). A row that adds a
  part (dungeon, boss) adds its point there plus what the bot does from it; an unknown point
  fails loudly. An unfinished region has `RegionDef.listed = false` (off the Realm Portal).
- **Fail fast (step 137):** every bot run now fails with `FAIL stalled in <phase> at waypoint <n> (<pos>):
  <chasing>; nav <nav>` after 60 game seconds with no progress (`_progress_watch`: no 1 m closer to the
  waypoint, no enemy near it losing HP or dying, no phase or waypoint change, no menu or pause).
  Boss fights, siege waves and a log's pause all show one of those, so they don't trip it. A
  `--region` run also has its own cap by start point (`REGION_CAPS`: field 1800, siege 900, dungeon 1500 game s; raise it when a
  route grows) and `check.sh` kills it after 1200 s (900 until step 247: the Crucible route with R3-14 and its boss fight outgrew it; the whole Gloamfen route takes about 8 min). A deliberate unreachable waypoint failed in about 2 min.
- `--region saltmere` is still region 1's normal run (no fixture).
- Refresh `gloamfen_entry.json` the way the Spire one is (below) when the player's growth changes.

## Hits to kill: work it out, don't count it
`$GODOT --headless --path . --script res://tools/hits_table.gd` puts the player's weapon hit
(`DamageCalc.physical`: weapon attack + STR, tech, the swing's combo multiplier, the enemy's
defence and resistance) against every regular kind's HP by rank, at the stages that meet them:
the starter kit at Lv 1 and 3, the Spire entry save at its level and at Lv 13, and Hard's start.
It flags any below the GDD 09 minimums (weak fodder 2, the rest 3, Elites 8, on the strongest
combo swing without a crit). Tune `Tuning.ROLE_HP` / `KIND_HP` / `VARIANT_MULTS` against it, then
confirm how rooms feel with a balance pass. It needs the Spire entry save for the Spire stages.

## Rules that save time
- Run a bot once per change set; batch edits first. Start it in the background and wait for its
  own completion notice; never attach a second watcher.
- Read the summary lines (`check.sh` prints failures and counters); grep logs, never cat them.
- The bot is immortal in the dungeon: KOs in the report are simulated from the damage it took.
- The unit runner calls every test in one frame, so `queue_free()` and `await` never complete. Since
  step 263 it frees whatever a test leaves under the root and logs `LEAK <test> left ...` in
  `.logs/unit.log` (step 161's curse enemy and step 262's leftover field broke the gun and blast tests
  that way). Still `free()` what you add, and never `await` in a test: code after it never runs.
  Static game state (e.g. `PlayerInput`'s last pad) outlives a file: reset it in the runner's
  `_reset_shared_state()`. A test passes alone but fails in the suite? `TEST_ORDER=reverse` or
  `TEST_ORDER=shuffle:<n>` reproduces an order problem.
- **One unit-test file while iterating (step 247):** `FORCE_CHECK=1 TEST_ONLY=<part of the file name> $GODOT --headless
  --path . --script res://tests/run_tests.gd` runs just those files (the hook asks for `FORCE_CHECK=1`); finish with
  `check.sh`. A new `class_name` needs `tools/sh/import.sh` first, or every test that loads it fails to parse.
