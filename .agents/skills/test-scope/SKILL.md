---
name: test-scope
description: Pick and run the narrowest EvoShard check a change needs (unit tests, quick bot, --spire bot, full playthrough, balance runs) and read the results. Use before any bot or balance run, when iterating on dungeon, enemy or balance changes, or to test something faster.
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
| Docs, `*.md`, skills only | `tools/sh/check.sh` (skips the unit tests by itself: none reads those files) | seconds |
| Tools, unit tests | `tools/sh/check.sh` (unit tests, side by side) | 1-3 min |
| Camp, menus, HUD, field, shops, loot, items, the player, title | `check.sh --smoke` (camp + field, stops at the Spire gate; + title bot) | ~4 min |
| Spire rooms, waves, secrets, Sluiceguard, boss uniques, the dungeon framework | `check.sh --spire` (the Spire alone, from the entry fixture) | ~5 min |
| Forge, evolution, saves, Hard / difficulty, elite traits, statuses, KO | `check.sh --late` (only the phases after the Spire, from the entry fixture) | ~3 min |
| Floor hazards, elite traits, shared enemy code (`scripts/enemies/` outside a region) | `--spire` while iterating, then `--split` once | |
| **One boss** (its script, moves, arena props) | `check.sh --region <key> --at <boss>`: `sluiceguard`, `leviathan` (saltmere), `thornwarden`, `matriarch` (gloamfen), `nine`, `custodian`, `boss` = Specimen Zero (aetherworks), `solarch`, `lunarch`, `astrarch`, `orrery` = the Sovereign (skyreach) | ~1-2 min |
| A later region's dungeon | `--region gloamfen --at dungeon`; `--region aetherworks --at dungeon` (~9 min); `--region skyreach --at sun`, `moon`, `star`, `citadel` | |
| A second floor | `--region <key> --at below` | |
| Shared enemy, combat, player or dungeon code | the region-1 run scope.py names, then once `python3 tools/sh/wide.py bosses` (its `also:` line) | ~7 min |
| Faults, the Deep, the Wager, Overload, Distortion, Challenge Runs (no bot plays them) | the `also:` line: `python3 tools/sh/wide.py fault`, `deep`, `wager`, `overload`, `distortion`, `challenge` | 1-5 min |
| **Before a build or a playtest**; after the last step of a batch lands (its coordinator) | `python3 tools/sh/wide.py`: everything, several at once | ~45 min + the unit tests |
| Region 2 siege (`rot_*`); the shared `gate_siege`/`siege_lane` (both regions) | `--region gloamfen --at siege` (+ `--region aetherworks --at siege`) | 3 min |
| Region 2 field (and its siege; never its dungeon) | `check.sh --region gloamfen` | 8 min |
| Region 3 field (and its Lockdown Siege, alone: `--at siege`; never the Crucible) | `check.sh --region aetherworks` (region runs time out at 1500 s, `REGION_TIMEOUT=<s>` overrides; a progress `beat` line prints each game minute) | |
| Region 4 field (Skyreach Isles; stops at the first sanctum's door) | `check.sh --region skyreach` | ~1-8 min |
| Region 1 across two of field / Spire / late | `check.sh --split` (smoke, spire, late and the title bot side by side) | 5.5-7 min |
| The `FULL_ONLY_CHECKS` (all kinds met, the first clear's Prime drop, Hard unlocked by it, a fresh field next trip): how a run carries from one area into the next | `check.sh --full` (one playthrough), with `FORCE_CHECK=1` | ~14 min |
| Enemy HP, defence, player damage, weapons (hits to kill) | `tools/hits_table.gd` (seconds), then a `--spire` balance pass | |
| Enemy counts, damage, cooldowns (how hard a room is) | `balance_run.gd -- --spire` ×3 | |

Shared tables (`Tuning`, `Enums`, `EnemyProfiles`, `Encounter`, `SliceContent`) follow the other files
changed with them: a region-3 enemy's `Tuning` row needs `--region aetherworks`, not `--full`.
A region change does not need `--smoke` or `--full` "to be safe" unless scope.py names region-1 files too.
**Two bot runs at once need a log folder each** (`SF_LOGS=<own dir> tools/sh/check.sh ...`): `--smoke`, `--spire`, `--late` and `--region` all write
`smoke.log`, so side by side they overwrite and count each other's PASS lines (step 461). `--split` handles this itself.

Logs are per worktree: `check.sh` writes `.logs/<kind>.log` in this worktree (`$SF_LOGS`, `tools/sh/env.sh`;
git-ignored) and prints their paths last. Never read or write a fixed `/tmp/*.log`: on Windows every worktree shares one
`/tmp`, and in playtest 4 two sessions read each other's results that way (step 359).
When scope.py names `--at <part>` (files only that part plays), the hook blocks the region's own route, which never plays it.
When a new area or file family appears, add its rule to `RULES` in `tools/sh/scope.py`. A new bot
check goes in the list of the mode that computes it (`QUICK_CHECKS`, `SPIRE_CHECKS`, `LATE_CHECKS`,
or `FULL_ONLY_CHECKS` if it needs two areas in one run): `scope.py --test` (run by `check.sh`) fails
on a check in no list, which would otherwise only ever be reported by `--full`.

## What check.sh does by itself (step 363)
- **Runs the unit tests as side-by-side shares** (4 on 4 cores: 3 min 10 s in a cloud container at step 596, 6 min 40 s before it); fewer next to a bot, which
  needs its own core. A share that dies or a test file that never ran is a FAIL. It exits 1 on any failure.
- **Skips what already passed** on exactly these game files (docs, `*.md` and skills don't count), and the unit
  tests when the game files equal main's. "skipped" is a pass: don't force it. `RERUN=1` repeats a run (flakes only).
- **Imports first** when a `class_name` or asset is new, so no `import.sh` before it.
- **One test file while iterating:** `check.sh --only <part of the name>[,<another>]` (seconds). The whole suite
  runs once, at the end; if `main` moved after that, the short re-test (`verify-and-ship` section 4) usually does.
- **To see output again, read the log** (`.logs/unit.log`, `.logs/smoke.log`); never rerun for it.

`check.sh` starts the unit tests, the bot and the title bot together (separate save files), so a
run takes as long as its slowest part, not the sum. A red unit test no longer stops the bot: read
the unit line first and discard the bot result if it is red for a reason you are about to fix.
Never start `--full` while iterating, and never as a default "to be safe": run what scope.py names.

## One boss alone, and the wide run (step 596)
- `tests/smoke_bosses.gd` (`SmokeBosses.STARTS`): the bot loads the region's entry fixture, is raised to the dungeon's top
  level and stands just inside the boss's room; the run ends when the room is cleared and reports that boss's own checks.
  `SMOKE_MODE=1` (Hard) to `3` (Nightmare) in front of the bot's own command plays it on that mode (step 664; `check.sh` plays Normal).
  **A new boss gets a row there**, a rule in `scope.py` and a job in `wide.py`.
- **A check that a boss showed a move must not hang on luck:** the bot kills quickly, so hold the boss at a share of its HP until the
  move was seen (`holds_bosses()` in `smoke_arena.gd`: Patient Nine, the Thornwarden, the Custodian, Specimen Zero, the Astrarch). A hazard that must hit it once: the bot goes and stands in it (`_under_a_star`). Never drop the check.
- `tools/sh/wide.py` runs jobs side by side, each with its own save folder and log (`.logs/wide/<job>.log`), skips what passed
  on the same files (so a stopped run goes on), and takes groups or single jobs (`--list`). Run it all **before a build or a
  playtest**, and once by the coordinator of a batch of side-by-side steps after the last one lands; never for one step: the per-step runs never play the regions a shared change doesn't name, so this is where a
  break in regions 2-4 or an endgame mode shows.
- **A region's own run is its field and siege, never its dungeon.** Until step 596 scope.py sent dungeon and Royal files to runs
  that never played them (`solarch.gd` to region 1). After adding a file family, check what the run it names really plays.

## Keep the unit tests quick (step 596)
- `python3 tools/sh/test_times.py`: the slowest files and tests of the last run; `--write` refreshes the runner's SLOW table (the
  shares are split by it). A test over 1 s prints a `SLOW` line.
- **Building a field takes 0.4-1.8 s.** Build one and roll on it many times, not one a roll; set `f.forced_waysides = [""]` in a
  test that isn't about waysides (planning them is a third to a half of the build).
- **Many seeds:** `for s in seeds(few, all)` (`TestCase`): an ordinary run takes the first few, `TEST_SWEEP=1` (the wide run's
  `unit` group) takes them all. Changed what such a test guards? `TEST_SWEEP=1 tools/sh/check.sh --only <file>` once.
- `check.sh --only a,b,c` runs the named files side by side too.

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

## Flaky checks, debugging the bot, balance runs (in `more.md`)
Read `more.md` when a bot run fails in a way its log doesn't explain (known flakes and their causes, stall
dumps), when hunting a flake, or before a balance run (skill `balance-pass`).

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
  `cp ~/.local/share/Godot/app_userdata/EvoShard/bot_spire_entry.json tests/fixtures/spire_entry.json`
  and commit it. (A stale machine entry shadows the fixture: delete it to test from the fixture.)
- A field change can't be checked with `--spire`; a Spire change can't be signed off with
  `--smoke` (it stops at the gate).

## --region <key>: a later region on its own
- `check.sh --region gloamfen` runs `tests/smoke_arena.gd -- --region gloamfen`: the bot loads
  `RegionDef.entry_fixture()` (`tests/fixtures/<key>_entry.json`, a player as they arrive after the
  previous region's boss: Lv 13, Spire cleared, region 1's stone and siege done), travels straight
  into the region (no camp, no region 1) and reports only that region's checks (`_report_region`).
- `--at <point>` picks the start (`REGION_STARTS` in the bot: `field`, and `siege` for Saltmere (that siege only), Gloamfen: the three idols
  lit, the causeway up, the player at its end, about 3 min, 9 checks). A row that adds a
  part (dungeon, boss) adds its point there plus what the bot does from it; an unknown point
  fails loudly. An unfinished region has `RegionDef.listed = false` (off the Realm Portal).
- **Fail fast (step 137):** every bot run now fails with `FAIL stalled in <phase> at waypoint <n> (<pos>):
  <chasing>; nav <nav>` after 60 game seconds with no progress (`_progress_watch`: no 1 m closer to the
  waypoint, no enemy near it losing HP or dying, no phase or waypoint change, no menu or pause).
  Boss fights, siege waves and a log's pause all show one of those, so they don't trip it. A
  `--region` run also has its own cap by start point (`REGION_CAPS`: field 1800, siege 900, dungeon 1500 game s; raise it when a
  route grows) and `check.sh` kills it after 1200 s (900 until step 247: the Crucible route with R3-14 and its boss fight outgrew it; the whole Gloamfen route takes about 8 min). A deliberate unreachable waypoint failed in about 2 min.
- **Loot the bot can't reach** (step 453): `ItemChase` (`tests/item_chase.gd`) gives up on an item after 6 s in one go or 12 s in
  all, for good. The log says `gave up on ...`; a stall on one item after that line is a new bug, not a known flake.
- `--region saltmere` is still region 1's normal run (no fixture).
- The later regions' fixtures are written from `BuildStages`' expected build (step 369): `tools/power_table.gd -- write=fixtures`, never by hand.

## Hits to kill: work it out, don't count it
`$GODOT --headless --path . --script res://tools/hits_table.gd` puts the player's weapon hit
(`DamageCalc.physical`: weapon attack + STR, tech, the swing's combo multiplier, the enemy's
defence and resistance) against every regular kind's HP by rank, at the stages that meet them:
the starter kit at Lv 1 and 3, the Spire entry save at its level and at Lv 13, and Hard's start.
It flags any below the GDD 09 minimums (weak fodder 2, the rest 3, Elites 8, on the strongest
combo swing without a crit). Tune `Tuning.ROLE_HP` / `KIND_HP` / `VARIANT_MULTS` against it, then
confirm how rooms feel with a balance pass. It needs the Spire entry save for the Spire stages.

## Rules that save time
- **A test that builds a dungeon or other node outside the tree must `free()` it.** The runner only sweeps nodes
  under root, so these live until Godot quits; step 384: seven unfreed Moonwell Sanctums made a unit share segfault
  on exit on Windows (every test passed, `check.sh` still exited 1). To find the file behind such a crash, halve the
  share's file list with `TEST_ONLY` until one is left.
- **A bot run that dies with signal 11 after "Caller thread can't call this function in this node (/root)"** is Godot's own sound
  bug, not your change (step 607, `docs/audio/README.md` §3): rare, on a busy machine. Check frames 2-4 of the backtrace end `38e11f8` or
  `38e127f`, `4c26a61`, `3b7f5b7` (Linux 4.4.1), then run it once more.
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
